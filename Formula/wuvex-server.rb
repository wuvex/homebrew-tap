# typed: strict
# frozen_string_literal: true

class WuvexServer < Formula
  desc "Self-hosted media server for movies, TV shows, and music videos"
  homepage "https://server.wuvex.net"
  version "0.9.0"
  license :cannot_represent

  if OS.mac?
    url "https://server.wuvex.net/releases/v0.9.0/wuvex-v0.9.0-universal-apple-darwin.tar.gz"
    sha256 "2b2641711b0fbf476fa49f3c57f994889ac90f75c038ccaec2dd274f423c115e"
  elsif OS.linux? && Hardware::CPU.arm?
    url "https://server.wuvex.net/releases/v0.9.0/wuvex-v0.9.0-aarch64-unknown-linux-musl.tar.gz"
    sha256 "63f38b9897c310948f44eb497b56d92eb31f83b0b62dab3ab5b8da7a118e525a"
  elsif OS.linux?
    url "https://server.wuvex.net/releases/v0.9.0/wuvex-v0.9.0-x86_64-unknown-linux-musl.tar.gz"
    sha256 "5a2db954b5e0e2cff98b90a6a13affa123f1d03dde0c6e99e77f6466e83e1cc3"
  end

  livecheck do
    url "https://server.wuvex.net/releases/manifest.json"
    strategy :json do |json|
      json.dig("channels", "stable", "version")
    end
  end

  preserve_rpath

  def install
    libexec.install "wuvex", "config", "licenses"
    %w[bin lib etc].each do |dir|
      libexec.install dir if File.directory?(dir)
    end
    libexec.install ".env.example" if File.exist?(".env.example")

    deuniversalize_machos

    (bin/"wuvex-server").write <<~SH
      #!/bin/sh
      set -eu
      export PATH="#{opt_libexec}/bin:$PATH"
      export LOCO_ENV="${LOCO_ENV:-production}"
      export WUVEX_INSTALL_KIND="${WUVEX_INSTALL_KIND:-homebrew}"

      case "${1:-}" in
        version|--version|-V|help|--help|-h)
          exec "#{opt_libexec}/wuvex" "$@"
          ;;
      esac

      DATA_DIR="${WUVEX_DATA_DIR:-#{var}/wuvex}"
      ETC_DIR="${WUVEX_ETC_DIR:-#{etc}/wuvex}"
      mkdir -p "$DATA_DIR/storage" "$DATA_DIR/tmp" "$DATA_DIR/logs" "$DATA_DIR/cloud-certs" "$ETC_DIR"
      chmod 700 "$DATA_DIR/cloud-certs" 2>/dev/null || true

      ENV_FILE="$ETC_DIR/wuvex.env"
      if [ -f "$ENV_FILE" ]; then
        set -a
        # shellcheck disable=SC1090
        . "$ENV_FILE"
        set +a
      fi

      KEY_FILE="$DATA_DIR/session.key"
      if [ -z "${SESSION_ENCRYPTION_KEY:-}" ]; then
        if [ ! -s "$KEY_FILE" ]; then
          if command -v openssl >/dev/null 2>&1; then
            openssl rand -hex 32 > "$KEY_FILE"
          else
            head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' > "$KEY_FILE"
          fi
          chmod 600 "$KEY_FILE"
        fi
        SESSION_ENCRYPTION_KEY="$(tr -d '\r\n' < "$KEY_FILE")"
        export SESSION_ENCRYPTION_KEY
      fi

      export PORT="${PORT:-5150}"
      export BINDING="${BINDING:-0.0.0.0}"
      export WUVEX_SERVE_WEB="${WUVEX_SERVE_WEB:-false}"
      export DATABASE_URL="${DATABASE_URL:-sqlite://$DATA_DIR/wuvex.sqlite?mode=rwc}"
      export WUVEX_QUEUE_URL="${WUVEX_QUEUE_URL:-sqlite://$DATA_DIR/wuvex-queue.sqlite?mode=rwc}"
      export WUVEX_STORAGE_ROOT="${WUVEX_STORAGE_ROOT:-$DATA_DIR/storage}"
      export WUVEX_LOG_DIR="${WUVEX_LOG_DIR:-$DATA_DIR/logs}"
      export TMPDIR="${TMPDIR:-$DATA_DIR/tmp}"

      cd "#{opt_libexec}"
      if [ "$#" -eq 0 ]; then
        exec "#{opt_libexec}/wuvex" start --server-and-worker --no-banner
      fi
      exec "#{opt_libexec}/wuvex" "$@"
    SH
    chmod 0755, bin/"wuvex-server"
    bin.install_symlink "wuvex-server" => "wuvex"
  end

  post_install_steps do
    mkdir_p "wuvex", base: :var
    mkdir_p "wuvex", base: :etc
  end

  def caveats
    <<~EOS
      Wuvex Media Server defaults to port 5150: http://localhost:5150

      Start background service:
        brew services start wuvex-server

      Data & config directories:
        Data:   #{var}/wuvex
        Config: #{etc}/wuvex/wuvex.env
    EOS
  end

  service do
    run [opt_bin/"wuvex-server", "start", "--server-and-worker", "--no-banner"]
    keep_alive true
    working_dir var/"wuvex"
    log_path var/"log/wuvex-server.log"
    error_log_path var/"log/wuvex-server.log"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/wuvex-server version")
    system opt_libexec/"bin/ffmpeg", "-version" if (opt_libexec/"bin/ffmpeg").exist?
  end
end
