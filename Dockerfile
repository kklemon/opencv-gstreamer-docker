FROM ubuntu:24.04

LABEL org.opencontainers.image.title="opencv-gstreamer-python" \
      org.opencontainers.image.description="Ubuntu 24.04 image with Python, OpenCV, and GStreamer support"

ARG DEBIAN_FRONTEND=noninteractive
ARG OPENCV_VERSION=4.10.0

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    build-essential \
    cmake \
    git \
    pkg-config \
    python3 \
    python3-dev \
    python3-pip \
    python3-numpy \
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
      -D PYTHON3_EXECUTABLE=/usr/bin/python3 \
      -D PYTHON3_INCLUDE_DIR="$(python3 -c 'import sysconfig; print(sysconfig.get_path(\"include\"))')" \
      -D PYTHON3_PACKAGES_PATH="$(python3 -c 'import site; print(site.getsitepackages()[0])')" \
    && cmake --build /opt/opencv/build --parallel "$(nproc)" \
    && cmake --install /opt/opencv/build \
    && ldconfig \
    && rm -rf /opt/opencv

RUN python3 -c "import cv2; print('OpenCV:', cv2.__version__)"

CMD ["python3"]
