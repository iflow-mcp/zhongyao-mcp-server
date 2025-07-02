# 1. Use the official Python image as a parent image
FROM python:3.13

# 2. Set the working directory in the container
WORKDIR /app

# 3. Install system dependencies
# sed is part of the base image, so we don't need to install it.
RUN apt-get update && apt-get install -y --no-install-recommends \
    libfuse2 \
    && rm -rf /var/lib/apt/lists/*

# 4. Copy, EXTRACT, FIX, and LINK ImageMagick
COPY ImageMagick/magick /app/magick-appimage
RUN chmod +x /app/magick-appimage && \
    \
    # Extract the AppImage. This process also installs files to system locations like /etc.
    /app/magick-appimage --appimage-extract && \
    \
    # --- START OF THE FIX ---
    # Modify ImageMagick's security policy using the correct system path.
    # We are editing the policy file that was installed directly into the container's /etc directory.
    sed -i 's/<policy domain="path" rights="none" pattern="@\*"\/>/<policy domain="path" rights="read|write" pattern="@*"\/>/' /etc/ImageMagick-6/policy.xml && \
    # --- END OF THE FIX ---
    \
    # Link the magick executable from the extracted directory to a standard PATH location
    ln -s /app/squashfs-root/usr/bin/magick /usr/local/bin/magick && \
    \
    # Clean up the original AppImage file and the extracted directory
    rm /app/magick-appimage && \
    rm -rf /app/squashfs-root

# 5. Install uv, the Python package installer
RUN pip install --no-cache-dir uv

# 6. Copy dependency definitions and install them
COPY pyproject.toml uv.lock* README.md ./
COPY src/zhongyao_mcp_server/zhongyao_mcp_server_sse.py ./src/zhongyao_mcp_server/zhongyao_mcp_server.py
RUN uv pip install --no-cache --system .

# 7. Copy the rest of the application code and assets
COPY font ./font

# 8. Copy the Docker-specific configuration file and rename it
COPY config.docker.ini /app/config.ini

# 9. Expose the port the app runs on
EXPOSE 8003

# 10. Specify the command to run on container startup
CMD ["zhongyao-mcp-server"]