class CustomInstall < Formula
  include Language::Python::Virtualenv

  desc "Install CIA files directly to Nintendo 3DS SD card"
  homepage "https://github.com/ihaveamac/custom-install"
  url "https://github.com/ihaveamac/custom-install.git",
      tag:      "v2.1",
      revision: "d12684d8bfbd793cd2e494f3a4ab3e8546b4a497"
  license "MIT"

  depends_on "python@3.12"

  resource "events" do
    url "https://files.pythonhosted.org/packages/f6/2b/b92ae30db60cb3c2043da3b72abf30158c92cc77922280b45e9edf36bbf8/Events-0.4.tar.gz"
    sha256 "01d9dd2a061f908d74a89fa5c8f07baa694f02a2a5974983663faaf7a97180f5"
  end

  resource "pycryptodomex" do
    url "https://files.pythonhosted.org/packages/a3/33/1e5040f7c82bce5db00a4101c159339263069717b1155b4b8fa710d19721/pycryptodomex-3.10.4.tar.gz"
    sha256 "acd3498a8ccf8ad20ce7daa5f7f5e6521465eeceb026f28a6adb0228dd9fcc6e"
  end

  resource "pyctr" do
    url "https://files.pythonhosted.org/packages/9b/bd/27f50caa85fd1a7ace26e8401b360baad3c18c6813b284978843740cf636/pyctr-0.6.0-py3-none-any.whl"
    sha256 "15480639022a200953b7eb659bd76f79b87ae0a12656f595438cb6fc6a895f22"
  end

  resource "save3ds_fuse" do
    url "https://github.com/hootyhoot/homebrew-tap/releases/download/v1.0-binary/save3ds_fuse-darwin-universal.tar.gz"
    sha256 "9ed671190ee31056427bdbc0211aeba285a23cb7011964af80f1817eb70fe0a9"
  end

  def install
    # Create a virtualenv and install dependencies
    venv = virtualenv_create(libexec, "python3.12")

    # Install Python dependencies into the virtualenv (excluding save3ds_fuse binary)
    venv.pip_install resources.reject { |r| r.name == "save3ds_fuse" }

    # Install the main script to libexec
    libexec.install "custominstall.py"

    # Extract and install the universal save3ds_fuse binary
    resource("save3ds_fuse").stage do
      (libexec/"bin/darwin").install "save3ds_fuse"
    end

    # Create a wrapper script that invokes the script with the virtualenv's Python
    (bin/"custom-install").write <<~EOS
      #!/bin/bash
      exec "#{libexec}/bin/python3" "#{libexec}/custominstall.py" "$@"
    EOS
    chmod 0755, bin/"custom-install"
  end

  def caveats
    <<~EOS
      \033[1;31m╔════════════════════════════════════════════════════════════════╗
      ║                         SETUP REQUIRED                         ║
      ╚════════════════════════════════════════════════════════════════╝\033[0m

      \033[1;33m1. Dump boot9.bin and movable.sed from your 3DS:\033[0m
         Follow the guide at: \033[1;34mhttps://ihaveamac.github.io/dump.html\033[0m

      \033[1;33m2. Install the finalization tool on your 3DS:\033[0m
         Download the latest custom-install-finalize.3dsx from:
         \033[1;34mhttps://github.com/ihaveamac/custom-install/releases\033[0m
         Copy it to /3ds/ folder on your SD card

      \033[1;32mUSAGE:\033[0m

      custom-install requires the following arguments in order:
        -b <boot9.bin>       Location of extracted boot9.bin
        -m <movable.sed>     Location of extracted movable.sed
        --sd <path>          Location of 3DS SD card root
        <cia files...>       One or more .cia files to install

      Example:
        custom-install -b ~/boot9.bin -m ~/movable.sed --sd /Volumes/3DSSD game.cia

      \033[1;33m⚠️  After succesfully installing a .cia, launch custom-install-finalize.3dsx
      from the Homebrew Launcher on your 3DS to complete the installation and for it to show up on the home screen.\033[0m
    EOS
  end

  test do
    assert_match "usage:", shell_output("#{bin}/custom-install --help 2>&1")
  end
end
