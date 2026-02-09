FROM ubuntu:24.04

LABEL org.opencontainers.image.title="opencv-gstreamer-python" \
      org.opencontainers.image.description="Ubuntu 24.04 image with Python, OpenCV, and GStreamer support"

ARG DEBIAN_FRONTEND=noninteractive
ARG OPENCV_VERSION=4.10.0
ARG PYTHON_VERSION=3.12

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    build-essential \
    cmake \
    git \
    pkg-config \
    xz-utils \
    libssl-dev \
    zlib1g-dev \
    libbz2-dev \
    libreadline-dev \
    libsqlite3-dev \
    libffi-dev \
    liblzma-dev \
    tk-dev \
    libgdbm-dev \
    libnss3-dev \
    uuid-dev \
    libgstreamer1.0-0 \
    libgstreamer1.0-dev \
    libgstreamer-plugins-base1.0-dev \
    gstreamer1.0-tools \
    gstreamer1.0-libav \
    gstreamer1.0-plugins-base \
    gstreamer1.0-plugins-good \
    gstreamer1.0-plugins-bad \
    gstreamer1.0-plugins-ugly \
    libavcodec-dev \
    libavformat-dev \
    libswscale-dev \
    libjpeg-dev \
    libpng-dev \
    libtiff-dev \
    libv4l-dev \
    && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    if echo "${PYTHON_VERSION}" | grep -Eq '^[0-9]+\.[0-9]+$'; then \
      PYTHON_FULL_VERSION="$(curl -fsSL https://www.python.org/ftp/python/ \
        | grep -oE '>[0-9]+\.[0-9]+\.[0-9]+/' \
        | tr -d '>/' \
        | grep "^${PYTHON_VERSION}\\." \
        | sort -V \
        | tail -1)"; \
    elif echo "${PYTHON_VERSION}" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then \
      PYTHON_FULL_VERSION="${PYTHON_VERSION}"; \
    else \
      echo "PYTHON_VERSION must be X.Y or X.Y.Z"; \
      exit 1; \
    fi; \
    if [ -z "${PYTHON_FULL_VERSION}" ]; then \
      echo "Could not resolve a CPython version for ${PYTHON_VERSION}"; \
      exit 1; \
    fi; \
    PYTHON_SERIES="$(echo "${PYTHON_FULL_VERSION}" | cut -d. -f1,2)"; \
    curl -fsSL "https://www.python.org/ftp/python/${PYTHON_FULL_VERSION}/Python-${PYTHON_FULL_VERSION}.tar.xz" -o /tmp/python.tar.xz; \
    mkdir -p /usr/src/python; \
    tar -xf /tmp/python.tar.xz -C /usr/src/python --strip-components=1; \
    cd /usr/src/python; \
    ./configure --prefix="/usr/local" --enable-shared --with-ensurepip=install; \
    make -j"$(nproc)"; \
    make altinstall; \
    ln -sf "/usr/local/bin/python${PYTHON_SERIES}" /usr/local/bin/python3; \
    ln -sf "/usr/local/bin/pip${PYTHON_SERIES}" /usr/local/bin/pip3; \
    ldconfig; \
    python3 -m pip install --no-cache-dir --upgrade pip setuptools wheel numpy; \
    rm -rf /tmp/python.tar.xz /usr/src/python

RUN git clone --branch "${OPENCV_VERSION}" --depth 1 https://github.com/opencv/opencv.git /opt/opencv

RUN cmake -S /opt/opencv -B /opt/opencv/build \
      -D CMAKE_BUILD_TYPE=Release \
      -D CMAKE_INSTALL_PREFIX=/usr/local \
      -D BUILD_opencv_python2=OFF \
      -D BUILD_opencv_python3=ON \
      -D BUILD_TESTS=OFF \
      -D BUILD_PERF_TESTS=OFF \
      -D BUILD_EXAMPLES=OFF \
      -D WITH_GSTREAMER=ON \
      -D WITH_FFMPEG=ON \
      -D OPENCV_GENERATE_PKGCONFIG=ON \
      -D PYTHON3_EXECUTABLE=/usr/local/bin/python3 \
      -D PYTHON3_INCLUDE_DIR="$(python3 -c 'import sysconfig; print(sysconfig.get_path(\"include\"))')" \
      -D PYTHON3_PACKAGES_PATH="$(python3 -c 'import site; print(site.getsitepackages()[0])')" \
      -D PYTHON3_NUMPY_INCLUDE_DIRS="$(python3 -c 'import numpy; print(numpy.get_include())')" \
    && cmake --build /opt/opencv/build --parallel "$(nproc)" \
    && cmake --install /opt/opencv/build \
    && ldconfig \
    && rm -rf /opt/opencv

RUN python3 -c "import cv2; print('OpenCV:', cv2.__version__)"

CMD ["python3"]
