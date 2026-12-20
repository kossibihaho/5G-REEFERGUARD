# Données de la campagne finale (19/12/2026)

Une répétition par essai. Seuls les résumés utiles au rapport sont conservés. Synthèse : [`experiments/results/analyse_resultats.md`](../results/analyse_resultats.md). Procédure : [`experiments/GUIDE_CAMPAGNE.md`](../GUIDE_CAMPAGNE.md).

| Fichiers | Contenu |
|---|---|
| `capa_parametres.txt`, `capa_resume.txt` | B0 : capacité du lien simulé (2 à 60 Mbit/s) |
| `e0_resume.csv` | E0 : 10 à 200 UE (détail : `experiments/E0/preuves/vtx_20261219_201142/`) |
| `e1_parametres.txt`, `e1-n*-r1.txt`, `e1_cpu_resume.txt` | E1 : 10 à 300 agents (livraison, délai, CPU) |
| `e2_parametres.txt`, `e2_resume.md` | E2 : 1, 2, 4 et 8 caméras |
| `e3_*`, `e3-miot-r1.txt`, `e3-coex-r1.txt`, `e3-tc.txt` | E3 : MIoT seul, vidéo seule, les deux, goulot de 10 Mbit/s |
| `e4-?-parametres.txt`, `e4-?-r1.txt`, `e4-?-tc.txt`, `e4_resume.md` | E4 : configurations A, B et C (livraison, délai, compteurs `tc`) |
| `iperf-?-miot.txt`, `iperf-?-embb.txt` | E4 : pertes iPerf3 MIoT (1 Mbit/s) et eMBB (15 Mbit/s) |
| `e4_delais.csv` | E4 : délai de chaque mesure MIoT (config, horodatage, délai en ms) |
| `video/<run>/` | `summary.csv` et `params.txt` de chaque scénario vidéo (E2, E3, E4) |
