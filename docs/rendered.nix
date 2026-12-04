{
  docs-raw,
  docs-home-manager-raw,
  revision,
  pandoc,
  runCommand,
}:
runCommand "docs" { nativeBuildInputs = [ pandoc ]; } ''
  mkdir -p "$out"

  {
    printf '# NixOS\n\n'
    cat ${docs-raw}
    printf '\n\n# Home Manager\n\n'
    cat ${docs-home-manager-raw}
  } | pandoc --from=markdown+lists_without_preceding_blankline --standalone \
    --shift-heading-level-by=1 --toc --toc-depth=2 \
    --metadata title="functorOS module options${revision}" --output="$out/index.html"
''
