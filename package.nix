{
  lib,
  stdenvNoCC,
  makeWrapper,
  bash,
  imagemagick,
  coreutils,
  findutils,
  gnugrep,
  gnused,
  mint-y-icons,
}:

stdenvNoCC.mkDerivation {
  pname = "mint-iconify";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = ./bin;
  };

  nativeBuildInputs = [ makeWrapper ];
  buildInputs = [ bash ]; # for patchShebangs

  installPhase = ''
    runHook preInstall
    install -Dm755 -t $out/bin bin/mint-iconify bin/mint-icons-build
    # MINT_Y: the Mint-Y theme whose tiles every icon is cut from.
    wrapProgram $out/bin/mint-iconify \
      --prefix PATH : ${lib.makeBinPath [ imagemagick coreutils gnused ]} \
      --set-default MINT_Y ${mint-y-icons}/share/icons/Mint-Y
    wrapProgram $out/bin/mint-icons-build \
      --prefix PATH : $out/bin:${lib.makeBinPath [ coreutils findutils gnugrep gnused ]} \
      --set-default MINT_Y ${mint-y-icons}/share/icons/Mint-Y
    runHook postInstall
  '';

  passthru = { inherit mint-y-icons; };

  meta = {
    description = "Redraw any app icon in the Linux Mint (Mint-Y) style, and build a Mint-Y theme covering all your apps";
    homepage = "https://github.com/KaleniG/mint-iconify";
    license = lib.licenses.mit;
    mainProgram = "mint-iconify";
    platforms = lib.platforms.linux;
  };
}
