class Memoria < Formula
  desc "90s-OVA-cyberpunk link archive for your terminal (fish/zsh/bash)"
  homepage "https://github.com/rdennler/memoria"
  url "https://github.com/rdennler/memoria/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "c8f67e1b3222909b273137a7457feafc8503894cd547e74ea39d9f1200d719d1"
  license "MIT"

  depends_on "fzf"

  def install
    bin.install "bin/m"
    prefix.install "sql"
    bash_completion.install "completions/m.bash" => "m"
    zsh_completion.install "completions/_m"
    fish_completion.install "completions/m.fish"
  end

  test do
    assert_match "memoria", shell_output("#{bin}/m help")
  end
end
