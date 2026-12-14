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

Vérifier le conteneur :

```bash
sudo docker ps
```

Consulter ses journaux :

```bash
sudo docker logs reeferguard-mongodb
```

Le conteneur MongoDB doit être en état `running`.

## 4. Vérification des interfaces réseau

Afficher les interfaces :

```bash
ip -br addr
```

Les interfaces attendues sont :

| Interface | Adresse IPv4 | Fonction |
|---|---|---|
| ogstun | 10.45.0.1/16 | eMBB |
| ogstun3 | 10.46.0.1/16 | MIoT |

Vérifier individuellement :

```bash
ip addr show ogstun
ip addr show ogstun3
```

Les interfaces doivent être présentes et configurées avec leurs adresses respectives.

## 5. Vérification de la connexion PFCP

Le SMF et le UPF communiquent par le protocole PFCP.

Consulter les journaux :

```bash
sudo journalctl -u open5gs-upfd -n 50 --no-pager
```

Rechercher le message :

```text
PFCP associated
```

Ce message indique que l'association PFCP entre le SMF et le UPF a été établie.

## 6. Tests d'enregistrement UERANSIM

Démarrer le gNodeB UERANSIM avec sa configuration validée :

```bash
sudo ./nr-gnb -c /chemin/vers/gnb.yaml
```

Démarrer ensuite l'UE eMBB :

```bash
sudo ./nr-ue -c /chemin/vers/ue-embb.yaml
```

Démarrer l'UE MIoT dans un autre terminal :

```bash
sudo ./nr-ue -c /chemin/vers/ue-miot.yaml
```

Les chemins et les noms des fichiers doivent correspondre aux configurations fournies par le responsable UERANSIM.

Vérifier les journaux du cœur Open5GS pour confirmer l'enregistrement des abonnés.

Résultat attendu :
- Enregistrement de l'UE eMBB.
- Enregistrement de l'UE MIoT.
- Communication entre le gNodeB et l'AMF.

## 7. Vérification des sessions PDU

Après l'enregistrement, vérifier les journaux SMF :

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

Les adresses peuvent varier selon les sessions et les configurations utilisées.

## 8. Vérification de la séparation des slices

Afficher les interfaces UE :

```bash
ip -br addr | grep uesimtun
```

Dans l'environnement de référence :

- `uesimtun0` correspond à la session eMBB.
- `uesimtun1` correspond à la session MIoT.

Vérifier les routes :

```bash
ip route
```

La séparation doit être cohérente avec les DNN et les réseaux configurés dans Open5GS.

## 9. Tests de connectivité

Tester les passerelles des réseaux :

```bash
ping -I uesimtun0 10.45.0.1
ping -I uesimtun1 10.46.0.1
```

Ces tests permettent de vérifier la connectivité entre les interfaces UE et les interfaces TUN du UPF.

Un échec doit conduire à examiner :
- L'état des interfaces TUN.
- Les routes.
- L'activation du forwarding IPv4.
- Les règles de filtrage et de NAT.
- Les journaux du SMF et du UPF.

Ne pas conclure à une connectivité opérationnelle sur la seule base de l'établissement des sessions PDU.

## 10. Critères de validation

| Test | Critère de réussite |
|---|---|
| Services Open5GS | Services principaux actifs |
| MongoDB | Conteneur en fonctionnement |
| Association PFCP | Association SMF-UPF établie |
| Enregistrement eMBB | UE enregistré |
| Enregistrement MIoT | UE enregistré |
| Session PDU eMBB | Session internet établie |
| Session PDU MIoT | Session miot établie |
| Séparation des slices | Réseaux et sessions distincts |
| Connectivité | Passerelles accessibles |

## 11. Rapport de validation

Pour chaque test, consigner :
- La date du test.
- La configuration utilisée.
- La commande exécutée.
- Le résultat observé.
- Une capture d'écran ou un extrait de journal.
- Le statut : réussi, échoué ou non testé.

La validation finale du projet nécessite de confirmer les sessions PDU et le trafic utilisateur sur les deux slices.
