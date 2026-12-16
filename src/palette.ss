;; The M3 color roles that the theme and the parts read. scripts/generate-palettes.mjs computes a
;; `ColorFamily` from a seed color; a role added here must also be emitted there.
;; Selection: <seed>.<variant>.<mode>, such as `teal.default.light`.

type Palette {
  name: String
  surface: Color
  surface_container_low: Color
  surface_container: Color
  surface_container_high: Color
  figure_surface: Color
  on_surface: Color
  on_surface_variant: Color
  primary: Color
  on_primary: Color
  primary_container: Color
  on_primary_container: Color
  secondary: Color
  secondary_container: Color
  on_secondary_container: Color
  tertiary: Color
  tertiary_container: Color
  on_tertiary_container: Color
  outline: Color
  outline_variant: Color
  ;; The inks again as RRGGBB, because LaTeX cannot read an ss Color.
  on_surface_hex: String
  on_primary_container_hex: String
  on_secondary_container_hex: String
  on_tertiary_container_hex: String
  is_dark: Bool = false
}

type ModePair {
  light: Palette
  dark: Palette
}

type ColorFamily {
  neutral: ModePair
  default: ModePair
  expressive: ModePair
}
