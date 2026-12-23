# How fighters are painted

`tools/figures/<scene name>.gd` (e.g. `iron_warden.gd` for `enemies/iron_warden.tscn`) -> `tools/bake_figures.sh iron_warden` -> `art/iron_warden.res`.
At run time `effects/figure_skin.gd` dresses the plain nodes of the .tscn in the baked pictures. Example: `hero.gd`.

- API: `tools/paint/figure.gd` (part, shape, limb, cut, oval, flip, moved, presets CLOTH IRON STEEL BONE STRAW LEATHER FLESH STONE WOOD FEATHER EMBER FLAT, palette). Every setting: uniforms of `tools/paint/shape.gdshader`.
- Units are game units; (0,0) is the ground between the feet, up is negative y, the figure faces RIGHT. Weapon parts use their pivot's own space (hand at 0,0, weapon along +x).
- `part(parent path, node name, at)`: parts are drawn in the order given. `at` = the point it hangs from (scripts rotate nodes around it).
- Polygon2D/Line2D of the .tscn that the recipe does not name are REMOVED. Anything a script reaches by name must be a part with that name, or be listed in `keep` (as "Visual/Name"). ColorRects and Node2D groups stay.
- Names decide the movement (`effects/motion.gd`: HEAD, CLOTH, LEGS, FEET lists): a cape must be called Cape..., a head part Helm..., a leg LegBack...
- "Glow..." and "Eye..." nodes ignore darkness. "Body" is tinted by the scripts (windup orange, peril red).
- The weapon must reach exactly as far as the old one did (it shows what hits). Hit areas are never touched.
- `size` scales the finished body (parts under Visual).
- At most 240 outline points per shape; paint detail with several shapes, not with one complicated one.
