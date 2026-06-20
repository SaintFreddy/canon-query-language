assert @fact:fav-color
  status: proposed
  kind: sym(fact)
  assertion: "Freddy's favorite color is teal."
  confidence: dec(0.9)
  content
    object_text: "teal"
    predicate: sym(favorite_color)
    subject_ref: @entity:freddy
  end content
  into @base:freddy-memory
end assert
