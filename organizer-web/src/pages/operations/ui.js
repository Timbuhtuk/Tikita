import { checkInPanel } from '../../features/check-in/ui.js';
import { doorSalePanel } from '../../features/door-sale/ui.js';

export async function operationsPage(container, { api }) {
  const events = await api.events();
  container.innerHTML = `<div class="page-head"><div><span class="eyebrow">EVENT NIGHT</span><h1>At the door</h1><p>Welcome guests, catch duplicate tickets and record walk-up sales.</p></div></div><div class="operation-grid" id="operation-grid"></div>`;
  const grid = container.querySelector('#operation-grid');
  grid.append(checkInPanel(api), doorSalePanel(api, events));
}
