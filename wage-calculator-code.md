# Lohnrechner Code

Stand: 2026-07-15

Diese Datei ist eine Kopie der relevanten Lohnrechner-Teile aus:

- `public/index.html`
- `src/server.mjs`
- `public/app.js`

## HTML

```html
<section id="wageCalculatorTool" class="content tool-panel">
  <div class="toolbar">
    <div>
      <div class="eyebrow">Tool</div>
      <h2>Lohnrechner</h2>
    </div>
    <button id="loadWageCalculator" class="primary compact-primary" type="button">Berechnen</button>
  </div>

  <div class="tool-controls">
    <section class="selected-panel">
      <label class="field">
        <span>Lohnkosten pro 1 PP</span>
        <input id="wageCalculatorWage" type="number" min="0" step="0.01" value="0.12" />
      </label>
      <label class="field">
        <span>Fidelity %</span>
        <input id="wageCalculatorFidelity" type="number" min="0" step="0.1" value="10" />
      </label>
      <div class="status">Rechnet wie im Spiel: Sell price - Wage cost, danach mit Produktionsbonus und Fidelity.</div>
    </section>
  </div>

  <div id="wageCalculatorStatus" class="status">Lohn eingeben und berechnen.</div>
  <section id="wageCalculatorSummary" class="compare-table-shell"></section>
  <section id="wageCalculatorRows" class="compare-table-shell"></section>
</section>
```

## Backend Helper fuer Produktionsbonus

Diese Helper gehoeren zum Lohnrechner, weil `getWageCalculatorReport(...)` die besten Produktionsboni je Produkt ueber `getBestProductionBonusByProduct(...)` ermittelt.

```js
function compactNumber(value) {
  if (typeof value !== "number") return value ?? null;
  return Number.isInteger(value) ? value : Number(value.toFixed(2));
}

function compactWageNumber(value) {
  if (typeof value !== "number") return value ?? null;
  return Number.isInteger(value) ? value : Number(value.toFixed(3));
}

function summarizeCountry(country) {
  if (!country) return null;
  return {
    id: country._id,
    name: country.name,
    code: country.code,
    money: compactNumber(country.money)
  };
}

const PRODUCTION_PRODUCT_ORDER = [
  "bread",
  "cookedFish",
  "steak",
  "cocain",
  "ammo",
  "lightAmmo",
  "heavyAmmo",
  "lead",
  "steel",
  "concrete",
  "iron",
  "oil",
  "petroleum",
  "limestone",
  "coca",
  "grain",
  "livestock",
  "fish",
  "wood",
  "paper"
];

const PRODUCT_PP_COSTS = {
  wood: 1,
  paper: 1,
  oil: 1,
  petroleum: 1,
  grain: 1,
  coca: 1,
  lightAmmo: 1,
  limestone: 1,
  iron: 1,
  lead: 1,
  livestock: 20,
  steak: 20,
  fish: 40,
  cookedFish: 40,
  steel: 10,
  concrete: 10,
  ammo: 4,
  heavyAmmo: 16,
  cocain: 200,
  bread: 10
};

const PRODUCT_INPUTS = {
  paper: [{ product: "wood", quantity: 1 }],
  oil: [{ product: "petroleum", quantity: 1 }],
  lightAmmo: [{ product: "lead", quantity: 1 }],
  steak: [{ product: "livestock", quantity: 1 }],
  cookedFish: [{ product: "fish", quantity: 1 }],
  steel: [{ product: "iron", quantity: 10 }],
  concrete: [{ product: "limestone", quantity: 10 }],
  ammo: [{ product: "lead", quantity: 4 }],
  heavyAmmo: [{ product: "lead", quantity: 16 }],
  cocain: [{ product: "coca", quantity: 200 }],
  bread: [{ product: "grain", quantity: 10 }]
};

const INDUSTRIAL_PRODUCTS = new Set(["ammo", "lightAmmo", "heavyAmmo", "lead", "steel", "concrete", "iron", "oil", "petroleum", "limestone"]);
const AGRARIAN_PRODUCTS = new Set(["coca", "grain", "livestock", "fish"]);

function getEthicAxisValue(ethics = {}, positiveKey, negativeKey) {
  if (typeof ethics[positiveKey] === "number") return ethics[positiveKey];
  if (typeof ethics[negativeKey] === "number") return -ethics[negativeKey];
  return 0;
}

function getEconomyAxes(ethics = {}) {
  return {
    economy: getEthicAxisValue(ethics, "industrialism", "agrarianism")
  };
}

function getEconomyBonusValue(axisValue) {
  if (!axisValue) return 0;
  return Math.abs(axisValue) === 2 ? 30 : 10;
}

function calculateProductionBonus({ axes, product, specializedItemBonus = 0, depositBonus = 0, isSpecializedItem = false }) {
  const economy = axes?.economy ?? 0;
  const industrialistBonus = INDUSTRIAL_PRODUCTS.has(product) && economy > 0 && (economy === 2 || isSpecializedItem)
    ? getEconomyBonusValue(economy)
    : 0;
  const agrarianBonus = AGRARIAN_PRODUCTS.has(product) && economy < 0 ? getEconomyBonusValue(economy) : 0;
  const effectiveDepositBonus = economy === 2 ? 0 : depositBonus;

  return {
    specializedItemBonus: compactNumber(specializedItemBonus),
    depositBonus: compactNumber(effectiveDepositBonus),
    rawDepositBonus: compactNumber(depositBonus),
    isDepositBonusBlockedByEthics: economy === 2 && depositBonus > 0,
    industrialistBonus: compactNumber(industrialistBonus),
    agrarianBonus: compactNumber(agrarianBonus),
    totalBonus: compactNumber(specializedItemBonus + effectiveDepositBonus + industrialistBonus + agrarianBonus)
  };
}

function getProductionBonusSourceLabel(entry) {
  if (!entry) return null;
  const parts = [];
  if (Number(entry.specializedItemBonus ?? 0) > 0) parts.push("Spezialisierung");
  if (Number(entry.depositBonus ?? 0) > 0 && entry.bestDeposit?.region?.name) parts.push(entry.bestDeposit.region.name);
  else if (Number(entry.depositBonus ?? 0) > 0) parts.push("Deposit");
  if (Number(entry.industrialistBonus ?? 0) > 0) parts.push("Industrialismus");
  if (Number(entry.agrarianBonus ?? 0) > 0) parts.push("Agrarismus");
  if (entry.isDepositBonusBlockedByEthics) parts.push("Deposit blockiert");
  return parts.join(" + ") || null;
}

async function getBestProductionBonusByProduct(apiKey) {
  const [countries, regions, marketPrices] = await Promise.all([
    getCountries(apiKey),
    getRegions(apiKey).catch(() => []),
    callWarera("itemTrading.getPrices", {}, apiKey)
  ]);

  const productSet = new Set(PRODUCTION_PRODUCT_ORDER.filter((product) => Number.isFinite(Number(marketPrices?.[product]))));
  for (const country of countries) {
    if (country.specializedItem && Number.isFinite(Number(marketPrices?.[country.specializedItem]))) productSet.add(country.specializedItem);
  }
  for (const region of regions) {
    if (region.deposit?.type && Number.isFinite(Number(marketPrices?.[region.deposit.type]))) productSet.add(region.deposit.type);
  }

  const depositByProduct = new Map();
  for (const region of regions) {
    const countryId = region.country ?? region.countryId;
    const product = region.deposit?.type;
    if (!countryId || !product) continue;
    if (!depositByProduct.has(product)) depositByProduct.set(product, new Map());
    const productDeposits = depositByProduct.get(product);
    const bonus = Number(region.deposit.bonusPercent ?? 0);
    const current = productDeposits.get(countryId);
    if (!current || bonus > current.depositBonus) {
      productDeposits.set(countryId, {
        depositBonus: bonus,
        region: {
          id: region._id,
          name: region.name ?? region.code ?? region._id
        }
      });
    }
  }

  const detailedCountries = await mapWithConcurrency(countries, 8, (country) => getCountryDetails(country, apiKey));
  const rulingPartyIds = [...new Set(detailedCountries.map((country) => country.rulingParty).filter(Boolean))];
  const allParties = await getAllParties(apiKey).catch(() => []);
  const partyById = new Map(allParties.filter((party) => rulingPartyIds.includes(party._id)).map((party) => [party._id, party]));
  const missingPartyIds = rulingPartyIds.filter((partyId) => !partyById.has(partyId));
  const missingParties = await mapWithConcurrency(missingPartyIds, 4, (partyId) => getPartyById(partyId, apiKey));
  for (const party of missingParties) {
    if (party?._id) partyById.set(party._id, party);
  }

  const bestByProduct = new Map();
  const rankingsByProduct = new Map();
  const products = [...productSet].sort((left, right) => {
    const leftIndex = PRODUCTION_PRODUCT_ORDER.indexOf(left);
    const rightIndex = PRODUCTION_PRODUCT_ORDER.indexOf(right);
    if (leftIndex !== -1 || rightIndex !== -1) return (leftIndex === -1 ? 999 : leftIndex) - (rightIndex === -1 ? 999 : rightIndex);
    return left.localeCompare(right);
  });

  for (const product of products) {
    const productDeposits = depositByProduct.get(product);
    for (const country of detailedCountries) {
      const party = partyById.get(country.rulingParty);
      const axes = party?.ethics ? getEconomyAxes(party.ethics) : null;
      const isSpecializedItem = country.specializedItem === product;
      const deposit = productDeposits?.get(country._id);
      const bonus = calculateProductionBonus({
        axes,
        product,
        specializedItemBonus: isSpecializedItem ? Number(country.rankings?.countryProductionBonus?.value ?? 0) : 0,
        depositBonus: Number(deposit?.depositBonus ?? 0),
        isSpecializedItem
      });
      const candidate = {
        product,
        marketPrice: Number(marketPrices?.[product] ?? 0),
        bestCountry: summarizeCountry(country),
        rulingParty: party ? { id: party._id, name: party.name ?? party._id } : null,
        bestDeposit: deposit ? { ...deposit, depositBonus: compactNumber(deposit.depositBonus) } : null,
        incomeTax: compactNumber(country.taxes?.income ?? 0),
        ...bonus
      };
      candidate.bonusName = getProductionBonusSourceLabel(candidate);
      if (!rankingsByProduct.has(product)) rankingsByProduct.set(product, []);
      rankingsByProduct.get(product).push(candidate);
      const current = bestByProduct.get(product);
      if (!current || bonus.totalBonus > current.totalBonus) {
        bestByProduct.set(product, candidate);
      }
    }
  }

  for (const [product, entries] of rankingsByProduct.entries()) {
    rankingsByProduct.set(
      product,
      entries.sort(
        (left, right) =>
          Number(right.totalBonus ?? 0) - Number(left.totalBonus ?? 0) ||
          Number(left.incomeTax ?? 0) - Number(right.incomeTax ?? 0) ||
          String(left.bestCountry?.name ?? "").localeCompare(String(right.bestCountry?.name ?? ""), "de", { sensitivity: "base" })
      )
    );
  }

  return { products, marketPrices, bestByProduct, rankingsByProduct };
}
```

Dieser Block erwartet im Server-Kontext diese bestehenden WarEra-Helfer:

```js
// API-/Cache-Helfer aus src/server.mjs:
// callWarera(endpoint, input, apiKey)
// getCountries(apiKey)
// getRegions(apiKey)
// getCountryDetails(country, apiKey)
// getAllParties(apiKey)
// getPartyById(partyId, apiKey)
// mapWithConcurrency(items, limit, mapper)
```

## Backend

```js
async function getWageCalculatorReport(options, apiKey) {
  const wage = Math.max(0, Number(options.wage ?? 0));
  const fidelityPercent = Math.max(0, Number(options.fidelityPercent ?? 0));
  const { products, marketPrices, bestByProduct, rankingsByProduct } = await getBestProductionBonusByProduct(apiKey);
  const rows = products
    .map((product) => {
      const row = bestByProduct.get(product);
      if (!row) return null;
      const marketPrice = Number(row.marketPrice ?? 0);
      const ppCost = Number(PRODUCT_PP_COSTS[product] ?? 1);
      const inputs = PRODUCT_INPUTS[product] ?? [];
      const inputCost = inputs.reduce(
        (sum, input) => sum + Number(input.quantity ?? 0) * Number(bestByProduct.get(input.product)?.marketPrice ?? marketPrices?.[input.product] ?? 0),
        0
      );
      const netSellPrice = marketPrice - inputCost;
      const sellPricePerProductionPoint = ppCost > 0 ? netSellPrice / ppCost : netSellPrice;
      const productionBonusPercent = Number(row.totalBonus ?? 0);
      const bonusRanking = (rankingsByProduct.get(product) ?? []).slice(0, 2).map((entry) => ({
        country: entry.bestCountry,
        totalBonus: compactWageNumber(Number(entry.totalBonus ?? 0)),
        incomeTax: compactWageNumber(Number(entry.incomeTax ?? 0)),
        bonusName: entry.bonusName ?? null,
        bestDeposit: entry.bestDeposit ?? null,
        rulingParty: entry.rulingParty ?? null
      }));
      const netBenefit = sellPricePerProductionPoint - wage;
      const netBenefitWithBonus = sellPricePerProductionPoint * (1 + productionBonusPercent / 100) - wage;
      const netBenefitWithBonusAndFidelity = sellPricePerProductionPoint * (1 + (productionBonusPercent + fidelityPercent) / 100) - wage;
      const incomeTaxPercent = Number(row.incomeTax ?? bonusRanking[0]?.incomeTax ?? 0);
      const netWage = wage * (1 - Math.max(0, incomeTaxPercent) / 100);
      return {
        ...row,
        marketPrice: compactWageNumber(marketPrice),
        inputs: inputs.map((input) => {
          const inputMarketPrice = Number(bestByProduct.get(input.product)?.marketPrice ?? marketPrices?.[input.product] ?? 0);
          return {
            product: input.product,
            quantity: input.quantity,
            marketPrice: compactWageNumber(inputMarketPrice),
            cost: compactWageNumber(Number(input.quantity ?? 0) * inputMarketPrice)
          };
        }),
        inputCost: compactWageNumber(inputCost),
        netSellPrice: compactWageNumber(netSellPrice),
        ppCost: compactWageNumber(ppCost),
        sellPricePerProductionPoint: compactWageNumber(sellPricePerProductionPoint),
        totalBonus: compactWageNumber(Number(row.totalBonus ?? 0)),
        incomeTax: compactWageNumber(Number(row.incomeTax ?? 0)),
        bonusName: row.bonusName ?? null,
        bonusRanking,
        secondBestBonus: bonusRanking[1] ?? null,
        wage: compactWageNumber(wage),
        netWage: compactWageNumber(netWage),
        fidelityPercent: compactWageNumber(fidelityPercent),
        netBenefit: compactWageNumber(netBenefit),
        netBenefitWithBonus: compactWageNumber(netBenefitWithBonus),
        netBenefitWithBonusAndFidelity: compactWageNumber(netBenefitWithBonusAndFidelity),
        profitPercent: wage > 0 ? compactWageNumber((netBenefitWithBonusAndFidelity / wage) * 100) : null,
        isProfitable: netBenefitWithBonusAndFidelity >= 0
      };
    })
    .filter(Boolean)
    .sort((left, right) => right.netBenefitWithBonusAndFidelity - left.netBenefitWithBonusAndFidelity || right.totalBonus - left.totalBonus);

  return {
    capturedAt: new Date().toISOString(),
    wage: compactWageNumber(wage),
    fidelityPercent: compactWageNumber(fidelityPercent),
    rows
  };
}
```

## Frontend

```js
function renderWageCalculatorReport(report) {
  const rows = report.rows ?? [];
  const profitableRows = rows.filter((row) => row.isProfitable);
  const bestRow = rows[0];
  const renderBonusCountryCell = (bonusEntry, fallbackCountry = null, fallbackDeposit = null, fallbackName = null) => {
    const country = bonusEntry?.country ?? fallbackCountry;
    const deposit = bonusEntry?.bestDeposit ?? fallbackDeposit;
    const bonusName = bonusEntry?.bonusName ?? fallbackName;
    return `
      <strong>${country?.name ?? "-"}</strong>
      ${bonusName ? `<div class="muted">${bonusName}</div>` : ""}
      ${deposit?.region?.name && deposit.region.name !== bonusName ? `<div class="muted">${deposit.region.name}</div>` : ""}
    `;
  };
  wageCalculatorSummary.innerHTML = `
    <div class="stat-grid">
      <div class="stat"><span>Wage cost (1 pts)</span><strong>${formatWageNumber(report.wage)}</strong></div>
      <div class="stat"><span>Fidelity bonus</span><strong>+${formatWageNumber(report.fidelityPercent)}%</strong></div>
      <div class="stat"><span>Produkte im Plus</span><strong>${formatNumber(profitableRows.length)} / ${formatNumber(rows.length)}</strong></div>
      <div class="stat"><span>Bestes Produkt</span><strong>${bestRow ? getProductLabel(bestRow.product) : "-"}</strong></div>
      <div class="stat"><span>Stand</span><strong>${new Date(report.capturedAt).toLocaleString("de-DE")}</strong></div>
    </div>
  `;
  wageCalculatorRows.innerHTML = `
    <table class="resource-table wage-table">
      <thead>
        <tr>
          <th>Produkt</th>
          <th>Netto/Item</th>
          <th>Preis/PP</th>
          <th>Net</th>
          <th>+ Bonus</th>
          <th>+ Fidelity</th>
          <th>Gewinn %</th>
          <th>Nettolohn</th>
          <th>Marktpreis</th>
          <th>Material</th>
          <th>Bester Bonus</th>
          <th>Bestes Land</th>
          <th>Lohnsteuer</th>
          <th>2. Bonus</th>
          <th>2. Land</th>
          <th>2. Lohnsteuer</th>
        </tr>
      </thead>
      <tbody>
        ${rows
          .map(
            (row) => `
              <tr>
                <td><strong>${getProductLabel(row.product)}</strong></td>
                <td>${formatWageNumber(row.netSellPrice)}</td>
                <td>${formatWageNumber(row.sellPricePerProductionPoint)}</td>
                <td><strong class="${row.netBenefit >= 0 ? "good-text" : "bad-text"}">${formatWageNumber(row.netBenefit)}</strong></td>
                <td><strong class="${row.netBenefitWithBonus >= 0 ? "good-text" : "bad-text"}">${formatWageNumber(row.netBenefitWithBonus)}</strong></td>
                <td><strong class="${row.isProfitable ? "good-text" : "bad-text"}">${formatWageNumber(row.netBenefitWithBonusAndFidelity)}</strong></td>
                <td>${row.profitPercent === null ? "-" : `${formatWageNumberFixed(row.profitPercent, 1)}%`}</td>
                <td>${formatWageNumber(row.netWage)}</td>
                <td>${formatWageNumber(row.marketPrice)}</td>
                <td>
                  ${formatWageNumber(row.inputCost ?? 0)}
                  ${
                    row.inputs?.length
                      ? `<div class="muted">${row.inputs
                          .map((input) => `${formatWageNumberFixed(input.quantity, 0)} ${getProductLabel(input.product)}`)
                          .join(" + ")}</div>`
                      : ""
                    }
                </td>
                <td><strong class="resource-bonus">+${formatWageNumberFixed(row.totalBonus, 1)}%</strong></td>
                <td>${renderBonusCountryCell(row.bonusRanking?.[0], row.bestCountry, row.bestDeposit, row.bonusName)}</td>
                <td>${formatWageNumberFixed(row.incomeTax ?? row.bonusRanking?.[0]?.incomeTax ?? 0, 1)}%</td>
                <td>${row.secondBestBonus ? `<strong class="resource-bonus">+${formatWageNumberFixed(row.secondBestBonus.totalBonus, 1)}%</strong>` : "-"}</td>
                <td>${row.secondBestBonus ? renderBonusCountryCell(row.secondBestBonus) : "-"}</td>
                <td>${row.secondBestBonus ? `${formatWageNumberFixed(row.secondBestBonus.incomeTax ?? 0, 1)}%` : "-"}</td>
              </tr>
            `
          )
          .join("")}
      </tbody>
    </table>
  `;
}

async function loadWageCalculatorReport(refresh = true) {
  const wage = Number(wageCalculatorWage.value ?? 0);
  const fidelityPercent = Number(wageCalculatorFidelity.value ?? 0);
  setBusyStatus(wageCalculatorStatus, "Lade Marktpreise und Produktionsboni...");
  showLoadingPlaceholder(wageCalculatorSummary, "Lohnrechnung wird vorbereitet...");
  showLoadingPlaceholder(wageCalculatorRows, "Produkte werden bewertet...");

  try {
    const params = new URLSearchParams({
      wage: String(Number.isFinite(wage) ? wage : 0),
      fidelityPercent: String(Number.isFinite(fidelityPercent) ? fidelityPercent : 0)
    });
    const result = await fetchJson(`/api/wage-calculator?${params}`, { refresh });
    renderWageCalculatorReport(result.report);
    wageCalculatorStatus.textContent = `Lohnrechner aktualisiert: ${new Date(result.report.capturedAt).toLocaleString("de-DE")}.`;
    clearBusyStatus(wageCalculatorStatus);
  } catch (error) {
    wageCalculatorStatus.textContent = error.message;
    wageCalculatorStatus.style.color = "var(--bad)";
    clearBusyStatus(wageCalculatorStatus);
  }
}

loadWageCalculator.addEventListener("click", () => loadWageCalculatorReport(true));
[wageCalculatorWage, wageCalculatorFidelity].forEach((input) => {
  input.addEventListener("change", () => {
    if (wageCalculatorRows.innerHTML) loadWageCalculatorReport(false);
  });
});
```
