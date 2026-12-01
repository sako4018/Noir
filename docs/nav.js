// Top navigation shared by every page.
function mountNav(current){
  const items=[['index.html','Начало'],['cards.html','Карти'],['markets.html','Акции'],['compare.html','Сравнение']];
  const links=items.map(([h,t])=>`<a href="${h}"${h===current?' class="cur"':''}>${t}</a>`).join('');
  document.body.insertAdjacentHTML('afterbegin',`<nav class="topnav" id="tn"><a class="b" href="index.html">${MARK}NOIR</a><div class="links">${links}</div><a class="btn" href="index.html#9">Покана</a></nav>`);
  const tn=document.getElementById('tn');const f=()=>tn.classList.toggle('solid',scrollY>30);addEventListener('scroll',f,{passive:true});f();
}
