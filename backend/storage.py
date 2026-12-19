"""Image validation (magic bytes) and storage (S3, or local disk for dev)."""
import os
import uuid

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
UPLOAD_DIR = os.environ.get("UPLOAD_DIR") or os.path.join(BASE_DIR, "uploads")

_s3 = None


def detect_image(data):
    """Return (extension, content_type) from the file's magic bytes, or None."""
    if data[:3] == b"\xff\xd8\xff":
        return ".jpg", "image/jpeg"
    if data[:8] == b"\x89PNG\r\n\x1a\n":
        return ".png", "image/png"
    if data[:6] in (b"GIF87a", b"GIF89a"):
        return ".gif", "image/gif"
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return ".webp", "image/webp"
    return None


def _client():
    global _s3
    if _s3 is None:
        import boto3
        from botocore.config import Config

        _s3 = boto3.client(
            "s3",
            region_name=os.environ.get("AWS_REGION", "us-east-1"),
            config=Config(connect_timeout=5, read_timeout=15, retries={"max_attempts": 2}),
        )
    return _s3


def save_image(data, ext, content_type):
    """Store the image under a random name; return the RELATIVE url '/memes/<name>'."""
    filename = uuid.uuid4().hex + ext
    bucket = os.environ.get("S3_BUCKET")
    if bucket:
        _client().put_object(
            Bucket=bucket,
            Key="memes/" + filename,
            Body=data,
            ContentType=content_type,
            CacheControl="public, max-age=31536000, immutable",
        )
    else:
        os.makedirs(UPLOAD_DIR, exist_ok=True)
        with open(os.path.join(UPLOAD_DIR, filename), "wb") as f:
            f.write(data)
    return "/memes/" + filename


def media_url(relative):
    """Apply PUBLIC_MEDIA_BASE to a relative url when building API responses."""
    return os.environ.get("PUBLIC_MEDIA_BASE", "").rstrip("/") + relative
