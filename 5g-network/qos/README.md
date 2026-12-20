# Regles tc de l'essai E4 (controle du trafic Linux)

Ces regles sont du controle de trafic de la VM. Elles ne constituent PAS une
implementation du slicing 3GPP et ne reservent aucune ressource radio.
La configuration des slices (S-NSSAI, DNN) est dans `5g-network/open5gs/`.

## Principe

Un goulot d'etranglement partage est cree a la sortie du pont Docker `dn-5g`,
sur le trafic montant (UE vers reseau de donnees). Le tri se fait sur l'adresse
source : 10.45.0.0/16 (slice eMBB) et 10.46.0.0/16 (slice MIoT). Ce sont les slices,
par leurs sous-reseaux distincts, qui rendent ce tri possible.

## Les trois configurations d'E4

    A : trafic partage      video et capteurs dans ue-embb       sudo ./tc-e4.sh shared
    B : slices sans tc      video dans ue-embb, capteurs dans ue-miot   sudo ./tc-e4.sh shared
    C : slices + tc         meme placement que B                 sudo ./tc-e4.sh prio
    reference               sans goulot                          sudo ./tc-e4.sh off

Parametres : RATE (10 Mbit/s), IOT_RATE (2 Mbit/s), QLEN (100 paquets), IFACE, DN_GW (passerelle de dn-5g, 172.30.0.1).

Le trafic emis par la VM elle-meme (source DN_GW : acquittements du backend MQTT, tests)
est place dans une classe a part (1:30, 1 Gbit/s) : seul le trafic montant des UE subit le goulot.
Sans cela, en mode prio, les acquittements MQTT du backend tomberaient dans la classe eMBB.
`./tc-e4.sh status` affiche files, classes, filtres et compteurs (a conserver comme preuve).

## Test du script avec du trafic reel (paire d'interfaces virtuelles, flux Python)

Video 30 Mbit/s offerte dans un goulot de 10 Mbit/s, 50 messages/s de 200 octets :

    sans goulot       : 347/347 messages, 0,1 ms, video 29,9 Mbit/s
    partage           : 72/347 messages, 113 ms, video 9,6 Mbit/s
    priorite MIoT     : 348/348 messages, 0,1 ms, video 9,6 Mbit/s
    priorite, capteurs dans le meme sous-reseau que la video : 95/348, 112 ms

Ce test valide le script. Validation sur la chaine 5G complete (2 UE, RATE=10, IOT_RATE=2) :
docs/Kossi.md (section 8.3) et experiments/validation/tc_e4/.
Campagne finale (19/12, RATE=10, IOT_RATE=2, configurations A, B et C) : experiments/results/resultats_E4.csv.

## Limites

- Les regles ne s'appliquent qu'au sens montant et disparaissent au redemarrage.
- Le tri par adresse source n'est possible que si les deux flux sont dans des slices distinctes.
- Aucune isolation radio : UERANSIM n'emule pas les couches radio basses.
