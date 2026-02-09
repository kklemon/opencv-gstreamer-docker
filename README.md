# opencv-gstreamer-docker

Ubuntu 24.04 based Docker image with Python, OpenCV (built from source), and GStreamer support.

## What this image includes

- Ubuntu 24.04 base
- CPython selected by `PYTHON_VERSION` build arg (`X.Y` or `X.Y.Z`)
- OpenCV built from source (`OPENCV_VERSION` build arg, default `4.10.0`)
- GStreamer runtime and plugin packages
- OpenCV build configured with `WITH_GSTREAMER=ON`
- CI-published tags for `py3.11`, `py3.12`, `py3.13`, and `py3.14`

## Build locally

```bash
docker build --build-arg PYTHON_VERSION=3.12 -t opencv-gstreamer:py3.12 .
docker build --build-arg PYTHON_VERSION=3.14 -t opencv-gstreamer:py3.14 .
```

Quick validation:

```bash
docker run --rm opencv-gstreamer:py3.12 python3 -c "import cv2; print(cv2.__version__)"
docker run --rm opencv-gstreamer:py3.12 python3 -c "print('GStreamer' in cv2.getBuildInformation())"
```

## GHCR publish automation

GitHub Actions workflow: `.github/workflows/ghcr-publish.yml`

Behavior:

- Pull requests to `master`: build only (no push)
- Pushes to `master`: build and push matrix images for Python `3.11`, `3.12`, `3.13`, `3.14`
- Tags matching `v*`: publish versioned tags for each Python version
- Manual trigger via `workflow_dispatch`

Published image name:

```text
ghcr.io/<owner>/<repo>
```

Examples:

```bash
docker pull ghcr.io/<owner>/<repo>:py3.11
docker pull ghcr.io/<owner>/<repo>:py3.12
docker pull ghcr.io/<owner>/<repo>:py3.13
docker pull ghcr.io/<owner>/<repo>:py3.14
docker pull ghcr.io/<owner>/<repo>:latest        # alias for py3.12 on master
docker pull ghcr.io/<owner>/<repo>:v1.0.0-py3.14
docker pull ghcr.io/<owner>/<repo>:v1.0.0        # alias for py3.12
```

## Using the build package in multi-stage builds

If you want a smaller app image, use this image as the OpenCV build package stage and copy only runtime artifacts.
Use a builder tag that matches your app runtime Python ABI (`py3.11` with Python 3.11, etc).

### Pattern A: Use the GHCR package as builder stage

```dockerfile
FROM ghcr.io/<owner>/<repo>:py3.14 AS opencv-build

FROM ubuntu:24.04
ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgstreamer1.0-0 \
    gstreamer1.0-libav \
    gstreamer1.0-plugins-base \
    gstreamer1.0-plugins-good \
    gstreamer1.0-plugins-bad \
    gstreamer1.0-plugins-ugly \
    && rm -rf /var/lib/apt/lists/*

# OpenCV + Python bindings installed by the builder image
COPY --from=opencv-build /usr/local /usr/local
RUN ldconfig

WORKDIR /app
COPY . /app
CMD ["python3", "main.py"]
```

### Pattern B: Build OpenCV in your own builder stage

This repository `Dockerfile` can be used as the build stage. In your final stage, install only runtime dependencies and copy `/usr/local` from the builder.

```dockerfile
FROM your-opencv-builder-image AS opencv-build

FROM ubuntu:24.04
# install only runtime packages...
COPY --from=opencv-build /usr/local /usr/local
RUN ldconfig
```

This pattern keeps compile tools (`cmake`, `gcc`, headers) out of the final runtime image while preserving the Python + OpenCV build pairing.
