"""Calcule le taux de livraison des mesures MIoT directement depuis PostgreSQL.

Taux de livraison = messages enregistrés / messages envoyés.
Messages envoyés, par agent : plus grand numéro de séquence (les agents numérotent de 1 à N).

Exemples :
    python3 calcul_taux.py --db-password 'MOT_DE_PASSE_DB'
    python3 calcul_taux.py --db-password 'MOT_DE_PASSE_DB' --prefix agentY-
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
    total_envoyes = sum(r[2] for r in rows)
    if args.detail:
        for agent, recus, envoyes in rows:
            print(f"{agent:<14} reçus {recus:>6} / envoyés {envoyes:>6}  "
                  f"taux {recus / envoyes:.1%}")

    print(f"Agents            : {len(rows)}")
    print(f"Messages envoyés  : {total_envoyes}")
    print(f"Messages reçus    : {total_recus}")
    print(f"Taux de livraison : {total_recus / total_envoyes:.2%}")


if __name__ == "__main__":
    main()
