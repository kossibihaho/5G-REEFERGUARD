# Expérience 1 : validation du chemin 5G de bout en bout

Dates : 10 et 11 décembre 2026. Machine : VM `reeferguard-vm01`.

## Objectif

Vérifier qu'un terminal simulé (UE) peut échanger du trafic avec un service du
réseau de données **en passant réellement par le cœur 5G** (UPF), dans les deux
sens, et que les deux familles de trafic (eMBB et MIoT) empruntent des
interfaces distinctes.

## Environnement

| Élément | Valeur |
|---|---|
| Cœur 5G | Open5GS 2.8.0~noble5 (AMF, SMF, UPF, NSSF), slices SST 1 (DNN `internet`) et SST 3 (DNN `miot`) |
| RAN simulé | UERANSIM v3.2.7, commit 1d1e154f869260b5e98f6905827b1bd9b8663afc |
| Système | Ubuntu 24.04, Docker 29.10.1 |
| Réseau de données | réseau Docker `dn-5g`, 172.30.0.0/24, mode `nat-unprotected` |
| UE | un espace de noms réseau par UE (`ue-embb`, `ue-miot`), voir `5g-network/ueransim/README.md` |

## 1. Enregistrement des UE et choix des slices

Journaux d'UERANSIM : le gNodeB se connecte au cœur et chaque UE s'enregistre.

~~text
[ngap] [info] NG Setup procedure is successful
[nas] [info] Initial Registration is successful
[nas] [info] PDU Session establishment is successful PSI[1]
[app] [info] Connection setup for PDU session[1] is successful, TUN interface[uesimtun0, 10.45.0.3] is up.   (UE eMBB)
[app] [info] Connection setup for PDU session[1] is successful, TUN interface[uesimtun0, 10.46.0.3] is up.   (UE MIoT)
~~

Journal de l'AMF (`/var/log/open5gs/amf.log`) : chaque UE est servi dans la
bonne slice et le bon DNN. `SD:0xffffff` signifie « pas de SD ».

~~text
UE SUPI[imsi-999700000000001] DNN[internet] S_NSSAI[SST:1 SD:0xffffff]
UE SUPI[imsi-999700000000002] DNN[miot]     S_NSSAI[SST:3 SD:0xffffff]
~~

## 2. Ping eMBB : aller et retour par le UPF

Commande : `sudo ip netns exec ue-embb ping -c 3 172.30.0.2`, avec trois
captures simultanées (`tcpdump`) : dans l'UE (`uesimtun0`), côté cœur (`ogstun`)
et sur le pont Docker.

~~text
64 bytes from 172.30.0.2: icmp_seq=1 ttl=63 time=6.03 ms
64 bytes from 172.30.0.2: icmp_seq=2 ttl=63 time=5.23 ms
64 bytes from 172.30.0.2: icmp_seq=3 ttl=63 time=4.25 ms
3 packets transmitted, 3 received, 0% packet loss
rtt min/avg/max/mdev = 4.249/5.168/6.028/0.727 ms

=== uesimtun0 (dans l'UE)
23:52:14.474755 IP 10.45.0.3 > 172.30.0.2: ICMP echo request, id 22375, seq 1, length 64
23:52:14.480658 IP 172.30.0.2 > 10.45.0.3: ICMP echo reply, id 22375, seq 1, length 64
23:52:15.476090 IP 10.45.0.3 > 172.30.0.2: ICMP echo request, id 22375, seq 2, length 64
23:52:15.481290 IP 172.30.0.2 > 10.45.0.3: ICMP echo reply, id 22375, seq 2, length 64
23:52:16.479348 IP 10.45.0.3 > 172.30.0.2: ICMP echo request, id 22375, seq 3, length 64
23:52:16.483579 IP 172.30.0.2 > 10.45.0.3: ICMP echo reply, id 22375, seq 3, length 64

=== ogstun (côté cœur, après le UPF)
23:52:14.477529 IP 10.45.0.3 > 172.30.0.2: ICMP echo request, id 22375, seq 1, length 64
23:52:14.477843 IP 172.30.0.2 > 10.45.0.3: ICMP echo reply, id 22375, seq 1, length 64
23:52:15.478470 IP 10.45.0.3 > 172.30.0.2: ICMP echo request, id 22375, seq 2, length 64
23:52:15.478540 IP 172.30.0.2 > 10.45.0.3: ICMP echo reply, id 22375, seq 2, length 64
23:52:16.481702 IP 10.45.0.3 > 172.30.0.2: ICMP echo request, id 22375, seq 3, length 64
23:52:16.481741 IP 172.30.0.2 > 10.45.0.3: ICMP echo reply, id 22375, seq 3, length 64

=== pont Docker br-c22e7b8872ed (réseau de données)
23:52:14.477628 IP 10.45.0.3 > 172.30.0.2: ICMP echo request, id 22375, seq 1, length 64
23:52:14.477820 IP 172.30.0.2 > 10.45.0.3: ICMP echo reply, id 22375, seq 1, length 64
23:52:15.478514 IP 10.45.0.3 > 172.30.0.2: ICMP echo request, id 22375, seq 2, length 64
23:52:15.478533 IP 172.30.0.2 > 10.45.0.3: ICMP echo reply, id 22375, seq 2, length 64
23:52:16.481719 IP 10.45.0.3 > 172.30.0.2: ICMP echo request, id 22375, seq 3, length 64
23:52:16.481735 IP 172.30.0.2 > 10.45.0.3: ICMP echo reply, id 22375, seq 3, length 64
~~

Lecture : chaque requête est suivie de sa réponse **aux trois points du
trajet**, donc le sens montant et le sens descendant traversent le UPF.

## 3. Ping MIoT : séparation des interfaces

Commande : `sudo ip netns exec ue-miot ping -c 3 172.30.0.2`, avec capture sur
`ogstun` (slice eMBB) et `ogstun2` (slice MIoT).

~~text
3 packets transmitted, 3 received, 0% packet loss
rtt min/avg/max/mdev = 3.364/4.243/5.851/1.138 ms

=== ogstun (slice eMBB)
(aucun paquet)

=== ogstun2 (slice MIoT)
23:55:54.260677 IP 10.46.0.3 > 172.30.0.2: ICMP echo request, id 22424, seq 1, length 64
23:55:54.261259 IP 172.30.0.2 > 10.46.0.3: ICMP echo reply, id 22424, seq 1, length 64
23:55:55.261268 IP 10.46.0.3 > 172.30.0.2: ICMP echo request, id 22424, seq 2, length 64
23:55:55.261321 IP 172.30.0.2 > 10.46.0.3: ICMP echo reply, id 22424, seq 2, length 64
23:55:56.263325 IP 10.46.0.3 > 172.30.0.2: ICMP echo request, id 22424, seq 3, length 64
23:55:56.263380 IP 172.30.0.2 > 10.46.0.3: ICMP echo reply, id 22424, seq 3, length 64
~~

Lecture : le trafic de l'UE MIoT passe uniquement par `ogstun2`, jamais par
`ogstun`.

## 4. Service sur la VM joignable par l'UE

~~text
$ python3 -m http.server 8080 --bind 10.45.0.1
$ sudo ip netns exec ue-embb curl -s -o /dev/null -w "HTTP %{http_code}\n" --max-time 5 http://10.45.0.1:8080
HTTP 200
~~

## 5. Message MQTT de conteneur frigorifique par la slice MIoT (cas d'usage A)

Courtier Mosquitto dans le réseau de données (172.30.0.3), message publié depuis
l'espace de noms `ue-miot` :

~~text
$ sudo ip netns exec ue-miot mosquitto_pub -h 172.30.0.3 -t reefer/test -m '{"conteneur":"C001","temp":4.2}'
{"conteneur":"C001","temp":4.2}                      <- reçu par mosquitto_sub

=== ogstun2 (slice MIoT)
09:13:40.508730 IP 10.46.0.4.46536 > 172.30.0.3.1883: Flags [S], seq 1628025996, ... length 0
09:13:40.509004 IP 172.30.0.3.1883 > 10.46.0.4.46536: Flags [S.], seq 3213075845, ack 1628025997, ... length 0
09:13:40.524356 IP 10.46.0.4.46536 > 172.30.0.3.1883: Flags [.], ack 1, ... length 0
09:13:40.524546 IP 10.46.0.4.46536 > 172.30.0.3.1883: Flags [P.], seq 1:15, ack 1, ... length 14
09:13:40.524591 IP 172.30.0.3.1883 > 10.46.0.4.46536: Flags [.], ack 15, ... length 0
09:13:40.526180 IP 172.30.0.3.1883 > 10.46.0.4.46536: Flags [P.], seq 1:5, ack 15, ... length 4

=== ogstun (slice eMBB)
(aucun paquet)
~~

Lecture : la connexion TCP (ouverture, données, accusés de réception) se fait
entre l'UE MIoT (10.46.0.4) et le courtier (port 1883), dans les deux sens, sur
`ogstun2` uniquement.

## 6. Essais négatifs : pourquoi des espaces de noms par UE

Avec l'UE lancé directement sur la VM, le trafic ne passait pas :

| Essai | Résultat |
|---|---|
| Ping vers 10.45.0.1 / 10.46.0.1 (adresses de la VM) | Réponses en 0,05 à 0,19 ms, compteurs `ogstun` à zéro : trafic local, test sans valeur |
| Ping vers un conteneur Docker, UE sur la VM | 100 % de perte ; les requêtes arrivent sur `ogstun` mais jamais sur `docker0` |
| Même essai avec un réseau Docker `nat-unprotected` | Même résultat ; `ip route get ... iif ogstun` répond `Invalid argument` (source rejetée car locale à la VM) |
| Avec `accept_local=1` et `ip rule iif ogstun lookup main` | Les requêtes et les réponses apparaissent sur le pont Docker, mais **aucune réponse sur `ogstun`** et 100 % de perte : le retour ne traverse pas le UPF |

Conclusion : l'adresse d'un UE placé sur la VM est une adresse locale de la VM, donc le
sens descendant n'est pas mesuré. Un espace de noms par UE règle le problème.

## Ce que cette expérience prouve

- Le chemin UE, gNodeB, UPF, réseau de données fonctionne dans les deux sens.
- Les slices eMBB et MIoT utilisent des DNN, des sous-réseaux et des interfaces distincts.
- Un message de capteur peut être transporté par la slice MIoT jusqu'à un courtier.

## Ce qu'elle ne prouve pas

- Aucune mesure de débit, de charge ni de taux de livraison : 3 pings, 1 message.
- Pas de réservation de ressources : la séparation par interface n'est pas de
  l'isolation radio, qui n'existe pas dans UERANSIM.
- Le chiffrement NAS est NEA0 (valeur par défaut de l'AMF).
- Tout tourne sur une seule VM : les délais de 3 à 6 ms ne représentent pas un
  réseau radio réel.

## Reproduire

~~text
sudo 5g-network/ueransim/ran-start.sh start
docker network create -d bridge --subnet 172.30.0.0/24 -o com.docker.network.bridge.gateway_mode_ipv4=nat-unprotected dn-5g
docker run -d --restart unless-stopped --name dn-test --network dn-5g alpine sleep infinity
sudo ip netns exec ue-embb ping -c 3 <adresse de dn-test>
~~
