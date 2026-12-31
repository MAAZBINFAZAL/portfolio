/* Illustrative state machine. Amounts are integer cents. */
function transition(credit, coin) {
  const total = credit + coin
  const vend = total >= 25
  return {credit: vend ? 0 : total, vend, change: Math.max(0, total - 25)}
}
if(typeof document !== 'undefined'){
  const machine=document.querySelector('#machine')
  let credit=0
  machine.addEventListener('click',event=>{
    const button=event.target.closest('[data-coin]')
    if(!button)return
    const coin=Number(button.dataset.coin)
    const next=transition(coin?credit:0,coin)
    credit=next.credit
    machine.querySelector('output').textContent=(next.vend?'Dispensed':'Waiting')+' · Credit '+credit+'¢ · Change '+next.change+'¢'
  })
}
