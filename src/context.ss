import "./palette" as { Palette }

;; Workaround: ss v0.9.2 lets a document register only a `Theme`, whose fields are fixed, so it
;; cannot carry the M3 roles. The palette is stored as an invisible placement on the first page
;; and read back with `select`. Not fixed at the cause because that needs a document setting for
;; user-defined values in ss itself. When ss has one, replace this module: `palette` is the only
;; reader.
type DeckPalette {
  value: Palette
}

fn display(self: Placed<DeckPalette>) -> Text
  return text("")
end

fn register_palette!(p: Palette) -> Void
  let home = first(doc_pages())
  let marker = place_on!(home, DeckPalette { value = p })
  ;; Pinned to the page corner: an unconstrained placement joins the page flow and moves the
  ;; first page's content.
  home ~ marker.left == home.left
  home ~ marker.top == home.top
end

fn palette() -> Palette
  let registered = select<DeckPalette>(docctx())
  if selection_empty(registered)
    report_error("m3e-slide: no palette is registered. Call m3::setup_deck!(palette) in the document block.")
  end
  return first(registered).value.value
end
