"""Calcule le taux de livraison des mesures MIoT directement depuis PostgreSQL.

Taux de livraison = messages enregistrés / messages envoyés.
Messages envoyés : --par-agent (valeur de --count des agents) multiplié par --nb-agents.
Sans ces options, estimation par la plus grande séquence reçue, qui ne voit pas la perte des derniers messages.

Exemples :
    python3 calcul_taux.py --db-password 'MOT_DE_PASSE_DB'
    python3 calcul_taux.py --db-password 'MOT_DE_PASSE_DB' --prefix agentY-
    python3 calcul_taux.py --db-password 'MOT_DE_PASSE_DB' --prefix agentY- --par-agent 200 --nb-agents 100
"""

import argparse

import psycopg2

QUERY = """
    SELECT agent_id,
           COUNT(*)      AS recus,
           MAX(sequence) AS envoyes
    FROM measurements
    WHERE agent_id LIKE %s
    GROUP BY agent_id
    ORDER BY agent_id
"""


def main():
    parser = argparse.ArgumentParser(description="Taux de livraison MIoT")
    parser.add_argument("--db-host", default="localhost")
    parser.add_argument("--db-name", default="reeferguard")
    parser.add_argument("--db-user", default="reeferguard")
    parser.add_argument("--db-password", required=True)
    parser.add_argument("--prefix", default="",
                        help="ne compter que les agents dont l'identifiant commence par ce préfixe")
    parser.add_argument("--detail", action="store_true", help="afficher le détail par agent")
    parser.add_argument("--par-agent", type=int,
                        help="messages envoyés par chaque agent (valeur de --count)")
    parser.add_argument("--nb-agents", type=int,
                        help="nombre d’agents lancés, pour compter ceux dont rien n’est arrivé")
    args = parser.parse_args()

    conn = psycopg2.connect(host=args.db_host, dbname=args.db_name,
                            user=args.db_user, password=args.db_password)
    try:
        with conn.cursor() as cur:
            cur.execute(QUERY, (args.prefix + "%",))
            rows = cur.fetchall()
    finally:
        conn.close()

    if not rows:
        print("Aucune mesure trouvée pour ce préfixe.")
        return

    total_recus = sum(r[1] for r in rows)
    if args.par_agent:
        # Nombre connu par le lanceur : la perte des derniers messages d’un agent est comptée
        rows = [(agent, recus, args.par_agent) for agent, recus, _ in rows]
    else:
        print("Attention : sans --par-agent, les envoyés sont estimés par la plus grande séquence reçue.")
    total_envoyes = sum(r[2] for r in rows)
    if args.par_agent and args.nb_agents:
        total_envoyes = args.par_agent * args.nb_agents  # un agent sans aucun message reçu compte aussi
    if args.detail:
        for agent, recus, envoyes in rows:
            print(f"{agent:<14} reçus {recus:>6} / envoyés {envoyes:>6}  "
                  f"taux {recus / envoyes:.1%}")

    print(f"Agents            : {len(rows)} avec au moins un message enregistré")
    print(f"Messages envoyés  : {total_envoyes}")
    print(f"Messages reçus    : {total_recus}")
    print(f"Taux de livraison : {total_recus / total_envoyes:.2%}")


if __name__ == "__main__":
    main()
