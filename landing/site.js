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

// A fresh Git checkout has the build guide but no local APK.
fetch('../Kuttu-Pustakam.apk', {method:'HEAD'}).then(response => {
  if (!response.ok || !response.headers.get('content-type')?.includes('android.package-archive')) return
  for (const link of document.querySelectorAll('[data-apk]')) {
    link.href = '../Kuttu-Pustakam.apk'
    link.download = 'Kuttu-Pustakam.apk'
    link.lastChild.textContent = 'Download for Android'
  }
  document.querySelector('.guide').hidden = false
}).catch(() => {})
