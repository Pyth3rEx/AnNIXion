# Targeted fixes over the pinned nixpkgs, as one overlay list so both the
# system configs (via system/overlays.nix) and the test package instances in
# flake.nix apply exactly the same set. Each entry is documented and meant to
# be dropped once nixpkgs carries the fix. Takes the flake inputs, so an entry
# can substitute a package pinned by an input.
{ inputs }:
[
  (_: prev: {
    pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
      (_: pyprev: {
        # gql 4.0.0's introspection-query AST tests compare against a string a
        # newer graphql-core formats differently; the library itself is fine.
        # Skip just those three so reptor and sysreptor keep building.
        gql = pyprev.gql.overridePythonAttrs (old: {
          disabledTests = (old.disabledTests or [ ]) ++ [
            "test_get_introspection_query_ast"
            "test_node_tree_with_loc"
          ];
        });
      })
    ];
  })

  (final: _: {
    # 1.7.6's vulnxscan dies mid-scan on repology.org's bot challenge
    # (tiiuae/sbomnix#350); 1.10.0 degrades the repology enrichment instead.
    sbomnix = inputs.sbomnix.packages.${final.stdenv.hostPlatform.system}.sbomnix;
  })

  (final: prev: {
    # nixpkgs' thc-hydra never wires up FreeRDP, so hydra's rdp module
    # reports "Compiled without FREERDP support" (#252). Re-run its own
    # configure-dir detection with freerdp added, since the dirs are baked
    # into `configure` by postPatch and an appended buildInputs alone won't
    # reach them.
    thc-hydra = prev.thc-hydra.overrideAttrs (
      old:
      let
        buildInputs = old.buildInputs ++ [ final.freerdp ];
        makeDirs =
          output: subDir:
          final.lib.concatStringsSep " " (
            map (path: final.lib.getOutput output path + "/" + subDir) buildInputs
          );
      in
      {
        inherit buildInputs;
        postPatch = ''
          substituteInPlace configure \
            --replace-fail '$LIBDIRS' "${makeDirs "lib" "lib"}" \
            --replace-fail '$INCDIRS' "${makeDirs "dev" "include"}" \
            --replace-fail "/usr/include/math.h" "${final.lib.getDev final.stdenv.cc.libc}/include/math.h" \
            --replace-fail "libcurses.so" "libncurses.so" \
            --replace-fail "-lcurses" "-lncurses"
        '';
      }
    );
  })
]
