# Procédure de test et de validation — 5G-REEFERGUARD

## 1. Objectif

Ce document décrit les vérifications permettant de valider le fonctionnement du cœur de réseau privé 5G Open5GS et son intégration avec UERANSIM.

Les tests couvrent :
- Le fonctionnement des Network Functions.
- La communication entre AMF, SMF et UPF.
- L'enregistrement des équipements utilisateurs.
- L'établissement des sessions PDU.
- La séparation des slices eMBB et MIoT.
- Le trafic utilisateur.

## 2. Vérification des services Open5GS

Exécuter :

```bash
sudo systemctl is-active open5gs-amfd open5gs-ausfd open5gs-nrfd open5gs-nssfd open5gs-smfd open5gs-upfd open5gs-udmd open5gs-udrd open5gs-pcfd
```

Résultat attendu : chaque service doit retourner `active`.

En cas d'échec :

```bash
sudo systemctl --failed --no-pager
```

Consulter les journaux :

```bash
sudo journalctl -u open5gs-amfd -n 30 --no-pager
sudo journalctl -u open5gs-smfd -n 30 --no-pager
sudo journalctl -u open5gs-upfd -n 30 --no-pager
```

## 3. Vérification de MongoDB

Vérifier que le conteneur est actif :

```bash
sudo docker ps --filter name=reeferguard-mongodb
```

Vérifier que MongoDB répond :

```bash
sudo docker exec reeferguard-mongodb mongo --quiet --eval "db.adminCommand('ping').ok"
```

Résultat attendu : `1`.

Consulter les journaux en cas de problème :

```bash
sudo docker logs --tail 50 reeferguard-mongodb
```

## 4. Vérification des interfaces réseau

Afficher les interfaces :

```bash
ip -br addr
```

Les interfaces attendues sont :

| Interface | Adresse IPv4 | Fonction |
|---|---|---|
| ogstun | 10.45.0.1/16 | eMBB |
| ogstun2 | 10.46.0.1/16 | MIoT |

Vérifier individuellement :

```bash
ip addr show ogstun
ip addr show ogstun2
```

Les interfaces doivent être présentes et configurées avec leurs adresses respectives.

Vérifier également le forwarding IPv4 :

```bash
sysctl net.ipv4.ip_forward
```

Résultat attendu :

```text
net.ipv4.ip_forward = 1
```

## 5. Vérification de la connexion PFCP

Le SMF et le UPF communiquent par le protocole PFCP.

Consulter les journaux :

```bash
sudo journalctl -u open5gs-upfd -n 50 --no-pager
sudo journalctl -u open5gs-smfd -n 50 --no-pager
```

Rechercher les messages indiquant l'établissement de l'association PFCP, notamment `PFCP associated`.

Ce message indique que l'association PFCP entre le SMF et le UPF a été établie.

## 6. Tests d'enregistrement UERANSIM

Se placer dans le répertoire UERANSIM :

```bash
cd ~/5G-REEFERGUARD/5g-network/ueransim
```

Vérifier la présence des configurations :

```bash
ls -l config/
```

Les fichiers attendus sont :
- `gnb.yaml`
- `ue-embb.yaml`
- `ue-miot.yaml`

Vérifier la présence des exécutables :

```bash
ls -l /opt/UERANSIM/build/nr-gnb
ls -l /opt/UERANSIM/build/nr-ue
```

Démarrer le gNodeB et les deux UE avec le script fourni :

```bash
sudo ./ran-start.sh start
```

Le script automatise :
- La création des espaces de noms réseau `ue-embb` et `ue-miot`.
- Le démarrage du gNodeB sur la VM.
- La vérification de la réussite de la procédure NG Setup.
- Le démarrage de chaque UE dans son propre espace de noms.
- La vérification de la création de l'interface `uesimtun0` pour chaque UE.

Vérifier l'état de l'environnement :

```bash
sudo ./ran-start.sh status
sudo ./ran-netns.sh status
```

Résultat attendu :
- Le gNodeB est connecté au cœur 5G.
- L'UE eMBB est démarré dans le namespace `ue-embb`.
- L'UE MIoT est démarré dans le namespace `ue-miot`.

## 7. Vérification des sessions PDU

Après l'enregistrement, consulter les journaux du SMF :

```bash
sudo journalctl -u open5gs-smfd -n 50 --no-pager
```

Résultat attendu :
- Une session PDU établie pour le DNN `internet`.
- Une session PDU établie pour le DNN `miot`.

Les adresses IPv4 attendues dans l'environnement de référence du projet sont :

| Slice | DNN | Adresse UE de référence |
|---|---|---|
| eMBB | internet | 10.45.0.3 |
| MIoT | miot | 10.46.0.3 |

Vérifier les adresses attribuées aux UE :

```bash
sudo ip netns exec ue-embb ip -br addr show uesimtun0
sudo ip netns exec ue-miot ip -br addr show uesimtun0
```

Les adresses peuvent varier selon les sessions et les configurations utilisées.

## 8. Vérification de la séparation des slices

Chaque UE possède son propre espace de noms réseau. Les interfaces `uesimtun0` ne sont donc pas directement visibles dans l'espace de noms principal de la VM.

Vérifier les interfaces :

```bash
sudo ip netns exec ue-embb ip -br addr
sudo ip netns exec ue-miot ip -br addr
```

Vérifier les routes de chaque UE :

```bash
sudo ip netns exec ue-embb ip route
sudo ip netns exec ue-miot ip route
```

La séparation doit être cohérente avec les DNN et les réseaux configurés dans Open5GS :
- eMBB : DNN `internet`, réseau `10.45.0.0/16`, interface UPF `ogstun`.
- MIoT : DNN `miot`, réseau `10.46.0.0/16`, interface UPF `ogstun2`.

## 9. Tests de connectivité

Tester la connectivité entre l'UE eMBB et la passerelle de son réseau :

```bash
sudo ip netns exec ue-embb ping -I uesimtun0 -c 4 10.45.0.1
```

Tester la connectivité entre l'UE MIoT et la passerelle de son réseau :

```bash
sudo ip netns exec ue-miot ping -I uesimtun0 -c 4 10.46.0.1
```

Ces tests permettent de vérifier la connectivité IP entre les UE et les passerelles TUN du UPF.

En cas d'échec, examiner :
- L'état des interfaces TUN.
- Les routes des UE.
- L'activation du forwarding IPv4.
- Les règles de filtrage et de NAT.
- Les journaux du SMF et du UPF.

Ne pas conclure à une connectivité opérationnelle sur la seule base de l'établissement des sessions PDU.

## 10. Critères de validation

| Test | Critère de réussite |
|---|---|
| Services Open5GS | Services principaux actifs |
| MongoDB | Conteneur actif et réponse au ping MongoDB |
| Forwarding IPv4 | Valeur égale à 1 |
| Interface eMBB | ogstun avec 10.45.0.1/16 |
| Interface MIoT | ogstun2 avec 10.46.0.1/16 |
| Association PFCP | Association SMF-UPF établie |
| Enregistrement eMBB | UE enregistré |
| Enregistrement MIoT | UE enregistré |
| Session PDU eMBB | Session internet établie |
| Session PDU MIoT | Session miot établie |
| Séparation des slices | DNN et réseaux distincts |
| Connectivité | Passerelles accessibles depuis les UE |

## 11. Rapport de validation

Pour chaque test, consigner :
- La date du test.
- La configuration utilisée.
- La commande exécutée.
- Le résultat observé.
- Une capture d'écran ou un extrait de journal.
- Le statut : réussi, échoué ou non testé.

La validation finale du projet nécessite de confirmer les sessions PDU et le trafic utilisateur sur les deux slices.

## 12. Arrêt de l'environnement UERANSIM

Pour arrêter les UE et le gNodeB :

```bash
sudo ./ran-start.sh stop
```

Pour arrêter les UE et supprimer également les espaces de noms et le pont réseau :

```bash
sudo ./ran-start.sh clean
```
