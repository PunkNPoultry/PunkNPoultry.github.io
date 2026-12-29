document.addEventListener("click", event => {
  const printButton = event.target.closest("[data-recipe-print]")
  if (!printButton) return

  event.preventDefault()
  document.querySelectorAll(".recipe-card.is-printing").forEach(card => {
    card.classList.remove("is-printing")
  })

  printButton.closest(".recipe-card")?.classList.add("is-printing")
  document.body.classList.add("printing-recipe")
  window.print()
})

window.addEventListener("afterprint", () => {
  document.querySelectorAll(".recipe-card.is-printing").forEach(card => {
    card.classList.remove("is-printing")
  })
  document.body.classList.remove("printing-recipe")
})
