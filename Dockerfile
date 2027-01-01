FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl unzip \
	&& rm -rf /var/lib/apt/lists/*

ARG GODOT_VERSION=4.7.2-stable
RUN curl -fsSL -o /tmp/godot.zip \
	"https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip" \
	&& unzip -q /tmp/godot.zip -d /opt/godot \
	&& mv /opt/godot/Godot_v${GODOT_VERSION}-stable_linux.x86_64 /usr/local/bin/godot \
	&& chmod +x /usr/local/bin/godot \
	&& rm -rf /tmp/godot.zip /opt/godot \
	&& curl -fsSL -o /tmp/templates.tpz \
	"https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_export_templates.tpz" \
	&& unzip -q /tmp/templates.tpz -d /tmp/templates \
	&& mkdir -p /root/.local/share/godot/export_templates/4.7.2.stable \
	&& mv /tmp/templates/templates/* /root/.local/share/godot/export_templates/4.7.2.stable/ \
	&& rm -rf /tmp/templates.tpz /tmp/templates

WORKDIR /app
COPY . /app
RUN mkdir -p /app/build/server \
	&& godot --headless --path /app --import \
	&& godot --headless --path /app --export-release "Linux Server" /app/build/server/snowball-server.x86_64

ENV PORT=9080
EXPOSE 9080
CMD ["/app/build/server/snowball-server.x86_64", "--headless"]
