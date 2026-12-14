# Kill-chain application menu, derived from the catalog: every AnNIXion
# .desktop entry. Vicinae does its own generic .desktop scan of
# ~/.local/share/applications/ — no menu-spec XML needed.
#
# Nothing here lists a tool. catalog/ is the list, and this file is the shape it
# takes once the desktop asks for it — so a tool that exists in the menu and not
# in the package set, or drawn but never shown, is no longer expressible.
{
  config,
  lib,
  ...
}:

let
  catalog = import ../../catalog { inherit lib; };

  execOf = import ./menu-lib.nix config.home.homeDirectory;

  de =
    {
      name,
      exec,
      icon,
      categories,
      genericName ? null,
      comment ? null,
      mimeType ? null,
      noDisplay ? false,
      wmClass ? null,
    }:
    lib.concatStringsSep "\n" (
      [
        "[Desktop Entry]"
        "Type=Application"
        "Name=${name}"
      ]
      ++ lib.optional (genericName != null) "GenericName=${genericName}"
      ++ [
        "Icon=${icon}"
        "Exec=${exec}"
        "Terminal=false"
        "Categories=${lib.concatStringsSep ";" categories};"
      ]
      ++ lib.optional (comment != null) "Comment=${comment}"
      ++ lib.optional (mimeType != null) "MimeType=${lib.concatStringsSep ";" mimeType};"
      ++ lib.optional (wmClass != null) "StartupWMClass=${wmClass}"
      ++ lib.optional noDisplay "NoDisplay=true"
    )
    + "\n";

  # ── Desktop entries ───────────────────────────────────────────────────────
  desktopEntries = lib.mapAttrs' (
    key: tool:
    lib.nameValuePair "annixion-${key}" (de {
      inherit (tool) name;
      genericName = tool.genericName or null;
      comment = tool.comment or null;
      wmClass = tool.wmClass or null;
      mimeType = tool.mimeType or null;
      icon = "annixion-${key}";
      exec = execOf tool;
      # The phase the tool lives under, then any it also earns a place in.
      categories = [ tool.category ] ++ map (p: catalog.byPath.${p}.category) (tool.alsoIn or [ ]);
    })
  ) catalog.tools;

in
{
  # .desktop files → ~/.local/share/applications/, the directory Vicinae
  # reads directly.
  home.file = lib.mapAttrs' (
    n: t: lib.nameValuePair ".local/share/applications/${n}.desktop" { text = t; }
  ) desktopEntries;
}
