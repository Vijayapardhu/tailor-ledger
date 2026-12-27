const samples={en:'“Where is Anusha’s blouse?”',te:'“అనూష బ్లౌజ్ ఎక్కడ ఉంది?”',hi:'“अनुषा का ब्लाउज़ कहाँ है?”'}
const phrase=document.querySelector('#phrase')
const options=document.querySelectorAll('.options button')
for(const option of options)option.addEventListener('click',()=>{
 for(const button of options)button.setAttribute('aria-pressed',String(button===option))
 phrase.lang=option.lang
 phrase.textContent=samples[option.lang]
})

const preview = document.querySelector('#preview')
const toggle = document.querySelector('#switch')
toggle.addEventListener('click', () => {
  const intake = preview.getAttribute('src') === 'book.png'
  preview.src = intake ? 'intake.png' : 'book.png'
  preview.alt = intake ? 'New order with contact and voice options' : 'Order book with fictional customer records'
  toggle.textContent = intake ? 'Show order book' : 'Show new order'
})

const stages = [
  ['Shoulder · 33 cm', 'Check the number and unit before saving.'],
  ['Rack 2 · Pink bag', 'Look for the star and tag B–16. Confirm the bag before pickup.'],
  ['₹500 due', 'The blouse costs ₹800. Anusha paid ₹300 in advance.']
]
const steps = document.querySelectorAll('.steps button')
steps.forEach((step, index) => step.addEventListener('click', () => {
  steps.forEach(button => button.setAttribute('aria-pressed', String(button === step)))
  const [title, note] = stages[index]
  document.querySelector('.ticket h3').textContent = title
  document.querySelector('.ticket p').textContent = note
}))

