class Qcat < Formula
  desc "Hardware-backed post-quantum encrypted transport"
  homepage "https://github.com/ekarulf/quantumcat"
  if OS.mac?
    url "https://github.com/ekarulf/quantumcat/releases/download/v0.0.7/qcat-darwin-arm64.tar.gz"
    sha256 "6f01b6f7144fb5185c298ac1095f47e30c8e0ec342439dfba19ddc63bab1c08e"
  elsif Hardware::CPU.arm?
    url "https://github.com/ekarulf/quantumcat/releases/download/v0.0.7/qcat-linux-arm64.tar.gz"
    sha256 "66e8b428491189452e2efb3e7a56bfedc63793b1ce3736610699f869d9524fc6"
  else
    url "https://github.com/ekarulf/quantumcat/releases/download/v0.0.7/qcat-linux-amd64.tar.gz"
    sha256 "352cb3c6b84850db17465252114d5d48b93e1f3127cf89c473a96afa59767f4a"
  end
  license "Apache-2.0"

  on_macos do
    depends_on arch: :arm64
    depends_on macos: :tahoe
  end

  def install
    bin.install "qcat"
    if OS.mac?
      libexec.install "qcat-se"
      system "codesign", "--verify", "--strict", bin/"qcat"
      system "codesign", "--verify", "--strict", libexec/"qcat-se"
    end

    doc.install "README.md", "BUILD_COMMIT", "BUILD_TOOLCHAIN"
    (pkgshare/"deploy").install Dir["deploy/*"]
  end

  def caveats
    <<~EOS
      On macOS, the Secure Enclave helper is private to this installation:
        #{opt_libexec}/qcat-se
      Only qcat is linked onto PATH. No identities or services are created.
      Secure Enclave use requires Apple Silicon and macOS 26 or newer.

      Restart running qcat services after upgrading, before brew cleanup.
      See the tap README for helper trust and privileged-installation requirements.
    EOS
  end

  test do
    version_output = shell_output("#{bin}/qcat version")
    assert_match "v#{version}", version_output
    build_commit = (doc/"BUILD_COMMIT").read.strip
    assert_match "commit    #{build_commit}", version_output
    assert_match "identity", shell_output("#{bin}/qcat --help")
    if OS.mac?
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
