class Qcat < Formula
  desc "Hardware-backed post-quantum encrypted transport"
  homepage "https://github.com/ekarulf/quantumcat"
  if OS.mac?
    url "https://github.com/ekarulf/quantumcat/releases/download/v0.0.19/qcat-darwin-arm64.tar.gz"
    sha256 "9c0ca81a325ab7b0043b414d934be93c890d77c3eb5f94622fc5f82a4f6f1ff6"
  elsif Hardware::CPU.arm?
    url "https://github.com/ekarulf/quantumcat/releases/download/v0.0.19/qcat-linux-arm64.tar.gz"
    sha256 "2f0f5ffab0bbf392ad4618063f41f24c29c0e858f54c1c315ad23577082eb58a"
  else
    url "https://github.com/ekarulf/quantumcat/releases/download/v0.0.19/qcat-linux-amd64.tar.gz"
    sha256 "6eafb89de919c6b95ff40d5a8e5d0a50cc39ae2377bfa147feec905f034e1a65"
  end
  license "Apache-2.0"

  on_macos do
    depends_on arch: :arm64
    depends_on macos: :tahoe
  end

  def install
    bin.install "qcat", "mosh-qcat", "qrelay"
    if OS.mac?
      libexec.install "qcat-se"
      system "codesign", "--verify", "--strict", bin/"qcat"
      system "codesign", "--verify", "--strict", bin/"mosh-qcat"
      system "codesign", "--verify", "--strict", bin/"qrelay"
      system "codesign", "--verify", "--strict", libexec/"qcat-se"
    end

    doc.install "README.md", "BUILD_COMMIT", "BUILD_TOOLCHAIN", "ThirdPartyNotices.txt"
    (pkgshare/"deploy").install Dir["deploy/*"]
  end

  def caveats
    <<~EOS
      On macOS, the Secure Enclave helper is private to this installation:
        #{opt_libexec}/qcat-se
      The tap installs qcat, mosh-qcat and qrelay on PATH.
      No identities or services are created.
      Secure Enclave use requires Apple Silicon and macOS 26 or newer.

      macOS Secure Enclave sessions started with qcat v0.0.9 or later keep
      their packaged helper across upgrades. Sessions started with v0.0.8 or
      earlier need their original keg until they exit or restart.
      See the tap README for helper trust and privileged-installation requirements.
    EOS
  end

  test do
    version_output = shell_output("#{bin}/qcat version")
    assert_match "v#{version}", version_output
    assert_match "github.com/tailscale/tailcat", (doc/"ThirdPartyNotices.txt").read
    build_commit = (doc/"BUILD_COMMIT").read.strip
    assert_match "commit    #{build_commit}", version_output
    assert_match "identity", shell_output("#{bin}/qcat --help")
    assert_match "mosh-qcat [OPTIONS]", shell_output("#{bin}/mosh-qcat --help")
    assert_match "-check", shell_output("#{bin}/qrelay --help 2>&1")
    if OS.mac?
      assert_match "--app", shell_output("#{bin}/qcat help connect")
      assert_predicate libexec/"qcat-se", :executable?
      refute_path_exists bin/"qcat-se"
    end

    # Exercise the installed binary through bin/opt symlinks, with a fixture
    # helper that returns one protocol response and never touches hardware.
    ENV.delete("QCAT_ENCLAVE_HELPER")
    ENV.delete("QCAT_SE_HELPER")
    keg = testpath/"Cellar/qcat/#{version}"
    (keg/"bin").mkpath
    (keg/"libexec").mkpath
    cp bin/"qcat", keg/"bin/qcat"
    (keg/"libexec/qcat-se").write <<~SH
      #!/bin/sh
      dd bs=5 count=1 of=/dev/null 2>/dev/null
      printf '\\000\\000\\000\\006\\000ready'
    SH
    chmod 0755, keg/"libexec/qcat-se"
    (testpath/"bin").mkpath
    (testpath/"opt").mkpath
    ln_s "../Cellar/qcat/#{version}/bin/qcat", testpath/"bin/qcat"
    ln_s "../Cellar/qcat/#{version}", testpath/"opt/qcat"
    chmod 0775, testpath/"Cellar"
    assert_equal "ready\n", shell_output("#{testpath}/bin/qcat debug")
    assert_equal "ready\n", shell_output("#{testpath}/opt/qcat/bin/qcat debug")

    chmod 0775, keg/"libexec"
    assert_match "ancestor is group/other writable",
                 shell_output("#{testpath}/bin/qcat debug 2>&1", 1)
  end
end
