(()=>{
 const q=id=>document.getElementById(id),svg=q('robot'),btn=q('play'),x=q('axisX'),y=q('axisY')
 let running=false,start=0,frame
 function draw(X,Y){
  x.value=Math.round(X);y.value=Math.round(Y)
  const dx=x.value-175,dy=y.value-357,a=180,b=205
  const elbow=Math.acos(Math.min(1,(dx*dx+dy*dy-a*a-b*b)/(2*a*b)))
  const shoulder=Math.atan2(dy,dx)-Math.atan2(b*Math.sin(elbow),a+b*Math.cos(elbow)),deg=180/Math.PI
  q('upper').setAttribute('transform','translate(175 272) rotate('+shoulder*deg+')')
  q('lower').setAttribute('transform','translate('+(175+a*Math.cos(shoulder))+' '+(272+a*Math.sin(shoulder))+') rotate('+(shoulder+elbow)*deg+')')
  q('tool').setAttribute('transform','translate('+x.value+' '+(y.value-85)+')')
  q('angles').textContent='J1 '+Math.round(shoulder*deg)+'°   J2 '+Math.round(elbow*deg)+'°'
 }
 function stop(){running=false;cancelAnimationFrame(frame);btn.textContent='▶ Run cycle'}
 function cycle(t){let phase=(t-start)/1200;draw(382+98*Math.cos(phase),325-155*Math.sin(phase)**2);frame=requestAnimationFrame(cycle)}
 btn.onclick=()=>{if(running)return stop();running=true;start=performance.now();btn.textContent='Ⅱ Pause';frame=requestAnimationFrame(cycle)}
 function point(e){stop();let p=new DOMPoint(e.clientX,e.clientY).matrixTransform(svg.getScreenCTM().inverse());draw(p.x,p.y)}
 svg.onpointerdown=e=>{svg.setPointerCapture(e.pointerId);point(e)}
 svg.onpointermove=e=>{if(svg.hasPointerCapture(e.pointerId))point(e)}
 x.oninput=y.oninput=()=>{stop();draw(x.value,y.value)}
 draw(435,245)
})()
