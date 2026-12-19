"""Publish this week's winner to SNS. Run by hand in the demo.

Needs DATABASE_URL and SNS_TOPIC_ARN in the environment.
"""
import sys

import db
import game
from notify import notify


def main():
    with db.transaction() as cur:
        board = game.leaderboard(cur)
    if not board["players"]:
        print("No finished games this week, nothing to publish.")
        return 0

    winner = board["players"][0]
    message = "Weekly winner (%s to %s): %s with %d" % (
        board["week_start"],
        board["week_end"],
        winner["username"],
        winner["score"],
    )
    print(message)
    if not notify("Weekly winner", message):
        print("NOT sent: check SNS_TOPIC_ARN and the log above.", file=sys.stderr)
        return 1
    print("Published to SNS.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
