"""Best-effort SNS notifications. notify() never raises."""
import logging
import os

log = logging.getLogger(__name__)
_sns = None


def notify(subject, message):
    """Publish to the team topic. Returns True only if SNS accepted it."""
    topic = os.environ.get("SNS_TOPIC_ARN")
    if not topic:
        return False
    try:
        global _sns
        if _sns is None:
            import boto3
            from botocore.config import Config

            _sns = boto3.client(
                "sns",
                region_name=os.environ.get("AWS_REGION", "us-east-1"),
                config=Config(connect_timeout=2, read_timeout=3, retries={"max_attempts": 1}),
            )
        # SNS subjects: max 100 chars, single line, ASCII
        subject = " ".join(str(subject).split())[:100]
        _sns.publish(TopicArn=topic, Subject=subject, Message=str(message))
        return True
    except Exception:
        log.exception("SNS notification failed (ignored)")
        return False
