document
  vflow_doc(LayoutPolicy.top)
  hflow_doc(LayoutPolicy.left)
end

page cover
  heading!("Slide Title", 1)
  text!("Your Name")
end

page overview
  let title = heading!("Overview", 1)
  let body = text! <<
  - Built with `ss` via `ss-template`.
  - Math works out of the box: $E = mc^2$.
  >>
  ~ body.top == title.bottom - 32
end
