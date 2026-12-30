export function localAreas(area) {
  const cells = [], row = Math.floor(area / 18000), col = area % 18000;
  for(let r=row-1;r<=row+1;r++) {
    if(r<0||r>=9000)continue;
    for(let c=col-1;c<=col+1;c++)cells.push(18000*r+((c+18000)%18000));
  }
  return cells;
}
export function canNotify({now,uid,role,area,updated,owner,cell,assigned}){
  return role === 'responder' && uid !== owner && !assigned &&
    Number.isInteger(area) && localAreas(cell).includes(area) &&
    updated<=now && now-updated<30*60*1000;
}
export function delivery(token,recipient,kind){
  if(!['offer','status'].includes(kind))throw new Error('Unknown update type');
  return {token, data:{kind,recipient}, android:{priority:'high', ttl:90000,collapseKey:kind}};
}
export function statusChanged(before,after) {
  return before!==after && ['accepted','resolved','cancelled'].includes(after);
}
