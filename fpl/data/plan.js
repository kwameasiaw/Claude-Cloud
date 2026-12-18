// Saved transfer plan, written by hand (fetch_fpl.py never touches this file).
// The page loads it into the planner once per plan id; after that the planner is yours to edit.
// Out prices are estimated selling prices (FPL keeps half of any rise); in prices follow the latest data.
window.FPL_PLAN = {
  id: "gw17-odegaard",
  gw: 17,
  ft: 2,
  title: "GW17: Ødegaard in, keep Wirtz and Gibbs-White",
  why: "Roll your free transfer at the GW16 deadline so you have 2 for GW17. Ajer → Hume frees £0.5m, which covers the £0.1m gap for Dewsbury-Hall → Ødegaard with £0.4m left over if Ødegaard's price rises. Check selling prices on the FPL transfers screen: if Dewsbury-Hall sells for £6.7m, you can make the straight swap for free in GW16.",
  moves: [
    { out: { id: 87, name: "Ajer", team: "BRE", price: 4.6 }, in: { id: 534, name: "Hume", team: "SUN", price: 4.1 } },
    { out: { id: 236, name: "Dewsbury-Hall", team: "EVE", price: 6.6 }, in: { id: 15, name: "Ødegaard", team: "ARS", price: 6.7 } }
  ]
};
