# RateCard LWC — Functionality Documentation

Full technical reference for the **Rate Card Builder** Lightning Web Component and its supporting Apex backend.

---

## 1. Overview

The `rateCard` LWC is a Salesforce Rate Card builder/editor used to configure **Minimum Commitments**, **Fixed Fees** (Setup / Support / Other), and **Billing Rules with Fee Tiers** against an agreement (Quote). It supports creating a brand-new Rate Card, editing an existing one, and **cloning** the latest Parent Rate Card version into an Amendment Agreement.

**Component folder:** `force-app/main/default/lwc/rateCard/`

| File | Purpose |
|---|---|
| `rateCard.html` | Template / UI (762 lines) |
| `rateCard.js` | Component logic, wires, handlers, save & clone flows |
| `rateCard.js-meta.xml` | Metadata — exposed on `lightning__RecordPage`, API v60.0 |
| `rateCardHelper.js` | Constants, factories (`createEmptyRule/Tier/Commitment/SupportFee`), mapping helpers |

**Related Apex:**
- `RateCardController.cls` — config, picklists, fee types, create/update, labels, status
- `RateCardService.cls` — transactional DML (create/update, commitments, fees, rules & tiers)
- `RateCardCloneController.cls` — clone source lookup (`getLatestParentRateCard`)
- `RateCardCloneControllerTest.cls` — test coverage for the clone controller

---

## 2. Modes & Context

The component behaves differently depending on the target object:

| Condition | Mode | Behavior |
|---|---|---|
| `objectApiName === 'Rate_Card__c'` | **Edit mode** (`isRateCardEditMode = true`) | Loads existing config, shows *System Information* section, footer Save/Cancel |
| Placed on a Quote / Omni FlexCard | **Builder mode** | Shows the builder header, allows Create |
| `agreementTemplateName === 'Amendment Agreement'` and not cloned and not edit mode | **Clone mode** | Shows the *Clone Parent Rate Card* button |
| Agreement status in `['In Execution','Pending Termination','Terminated']` and user is **not** System Admin | **Read-only** | All inputs disabled; footer hidden |

- `recordId`, `objectApiName`, `agreementTemplate` are `@api` props.
- On a Quote (via `omniJsonData.ContextId`), `recordId` falls back to the ContextId (`rateCard.js:200`).

---

## 3. Header & Top Bar

- **Builder header** (`showBuilderHeader`) — shown only when NOT on the Rate Card object: *Commercial Operations → Rate Card Builder*.
- **Request Custom Label** button — shown when `isFixedFeesClicked`; opens a modal (`isModalOpen`) embedding `lightning-flow flow-api-name="Request_Custom_Label"`. Closes when the flow finishes (`handleFlowStatusChange`).
- **Agreement Template** — read-only input (`agreementTemplateName`).
- **Cloned From** — read-only input shown when `isCloned` (e.g., `"MSA for Publishers v2 (Amendment)"`).
- **Clone Parent Rate Card** button (`handleCloneParentClick`) — see [Section 8 — Clone](#8-clone-parent-rate-card).

---

## 4. Minimum Commitment Configuration

Shown when `showMinimumCommitment` (from template config). Header has **Add Commitment** (`handleAddCommitment`); each commitment box has a delete button (`handleDeleteCommitment`).

### 4.1 Fields common to all commitments
| Field (API) | UI |
|---|---|
| `Commitment_Category__c` | Combobox (`typeOptions`) — drives category-specific fields |
| `Start_Date__c` | Date input |
| `End_Date__c` | Date input |
| `Period__c` *(commented out in HTML)* | Combobox — still read/loaded |
| `Status__c` *(commented out)* | Combobox — still read/loaded |

### 4.2 Category-conditional fields (`deriveCommitmentCategoryFlags` in helper)
| Category | Extra fields |
|---|---|
| **Inventory-Based** | `Direction__c` (combobox), `Inventory_Requirements__c` (checkbox group, stored `;`-separated), `Target_Impressions__c` (number) |
| **Spend-Based** | `Spend_Type_Focus__c` (combobox), `Target_Amount__c` (currency) |
| **Fee-Based** | `Scope__c` (combobox), `Target_Amount__c` (currency) |

`handleCommitmentChange` updates the row in place; changing the category recomputes `isInventoryBased / isSpendBased / isFeeBased`.

---

## 5. Rate Card Fee Configuration

The section is visible when `showFeeConfigurationSection` (`showFixedFees || showBillingRules || isFixedFeesVisible || isBillingRulesVisible`). Two toggle buttons: **Configure Fixed Fees** / **Configure Billing Rules** (`handleConfigureFixedFees`, `handleConfigureBillingRules`).

### 5.1 Fixed Fees

**Setup Fee** (`rateCard.*`, `handleRateCardChange`)
- `Setup_Fee_Enabled__c` (checkbox) — when checked reveals: `Setup_Fee_Amount__c`, `Setup_Fee_Description__c`, `Setup_Invoice_On__c`

**Support Fees** (list, `supportFees[]`, `handleSupportFeeChange`)
- Header **Add Support Fee** (`handleAddSupportFee`) adds a new fee pre-enabled.
- Per fee (delete via `handleDeleteSupportFee`):
  - `Support_Fee_Enabled__c` (checkbox) — when checked reveals:
  - `Tier__c` (combobox `tierOptions`), `Amount__c` (currency), `Service_Type__c` (combobox), `Fee_Description__c` (text), `Invoice_On__c` (combobox), `Inclusion__c` (textarea)

**Other Non-Standard Fee** (`rateCard.*`)
- `Other_Fee_Enabled__c` (checkbox) — when checked reveals: `Other_Fee_Description__c`, `Other_Fee_Amount__c`, `Other_Fee_Invoice_On__c`

### 5.2 Billing Rules (list, `billingRules[]`)

Header **Add Billing Rule** (`addRule`); per rule delete via `deleteRule`.

**Rule fields:**
| UI field | SObject API |
|---|---|
| `feeType` (combobox `feeTypeOptions`, **required**) | `Fee_Type__c` |
| `ruleName` (combobox, dynamic) | `Rule_Name__c` |
| `otherRuleName` (shown only when `ruleName === 'Other'`) | `Other_Rule_Name__c` |
| `sspfee` (shown when `feeType === 'SSP Fee'`) | `SSP_Fee__c` |
| `marginType` (shown when `feeType === 'Market Operator Margin'`) | `Margin_Type__c` |
| `CommissionPercentage` (margin = Sales Commission) | `Commission_Percentage__c` |
| `RevenueShare` (margin = Revenue Share) | `Revenue_Share__c` |
| `FixedPublisherPriceCPM` + `SalesPriceCPM` (margin = Fixed Publisher Price) | `Fixed_Publisher_Price_CPM__c`, `Sales_Price_CPM__c` |
| `supplyLabel` / `demandLabel` (`lightning-record-picker` on `Label_Mapping__c`) | `Supply_Label__c`, `Demand_Label__c` |
| `startDate` / `endDate` (**required**, end must be after start) | `Effective_Start_Date__c`, `Effective_End_Date__c` |
| `feeTier` (combobox, dynamic) | `Tier_Type__c` |

**Dynamic dependency loading** (`handleRuleChange`, `rateCard.js:834`):
- On fee type change, calls `getDefaultLabels`, `getAllowedTierTypes`, `getRuleNamesFromRuleMapping` (per `agreementTemplate + feeType`) to populate default supply/demand labels, allowed tier types, and rule names.
- Label pickers use `buildLabelFilter(category, feeType, agreementTemplateName)`.
- `Margin__c` is computed client-side as `SalesPriceCPM - FixedPublisherPriceCPM`.

### 5.3 Fee Tiers (`rule.tiers[]`)

Shown when `rule.showFeeTierConfiguration` (i.e., a fee tier is selected). Each tier row:
- **From / To** values (`tier.startValue`, `tier.endValue` → `From__c`, `To__c`) — shown for Incremental/Discounted tiers (`showStartEndValues`).
- **Rate** — currency `CPM_Rate__c` (dollar) or percent `Flat_Tier_Percentage__c` for Flat Percentage / SSP (driven by `isPercentageRate`).
- **Billing Frequency** (`Billing_Frequency__c`) — shown for Discounted tiers (`isDiscounted`).
- **Add Tier** (`addTier`) / **Delete Tier** (`deleteTier`) buttons — add/delete only shown per `showAddTierBtn` / `showDeleteTierBtn` logic.

**Tier type UI flags** computed in `updateRuleTierFlags` / helper `mapBillingRulesWithTiers`:
- `Flat CPM`, `Flat Percentage` → flat (no add-tier btn, single rate field)
- `Incremental CPM Tiers`, `Discounted CPM Tiers` → multiple tiers, From/To + rate

---

## 6. System Information (Edit mode only)

`isRateCardEditMode` renders a `lightning-record-view-form` for `Rate_Card__c`:
- Created By (`CreatedById`), Last Modified By (`LastModifiedById`), `CreatedDate`, `LastModifiedDate` — read-only, system fields.

---

## 7. Footer Actions

Shown only when NOT read-only:
- **Cancel** (`handleCancel`) — reloads page on Rate Card object; otherwise fires `close` custom event.
- **Save** (`handleSave`) — disabled while saving (`isSaving`).

---

## 8. Clone Parent Rate Card

### 8.1 Trigger
- Button `handleCloneParentClick` appears when `showCloneBanner`: template = **Amendment Agreement**, not yet cloned, and not edit mode.

### 8.2 Flow
1. Guards: requires `recordId`; blocks while `isCloneLoading`.
2. Calls `RateCardCloneController.getLatestParentRateCard(amendmentAgreementId)`.
3. On success sets clone state: `isCloned`, `clonedFromName` (`sourceRateCardName`), `clonedFromRateCardId`, `parentAgreementId`, `sourceVersionNumber`, `newVersionNumber`.
4. Temporarily swaps `recordId` to the **source** rate card and calls `loadExistingConfiguration()` (re-queries via `getRateCardConfiguration`), then restores the amendment context/template/read-only flag.
5. Re-keys every cloned row (commitments, support fees, rules, tiers): strips `Id` / `recordId` / `Rate_Card__c` lookups and assigns fresh `uiId`/`uid`.
6. `applyCloneSectionState()` decides which sections/tabs show based on the cloned data.
7. Shows success toast: *"Rate Card values cloned from … Review the values and click Save."*
8. On failure: resets clone state and shows a sticky error toast.

### 8.3 Controller logic (`RateCardCloneController.getLatestParentRateCard`)
1. Resolves the parent-agreement field on `Quote` (`Parent_Agreement__c` / `ParentAgreement__c` / `Original_Agreement__c`).
2. Validates: amendment template; parent agreement populated; **no Rate Card already exists for the amendment** (re-cloning blocked); source exists.
3. Finds the latest source Rate Card: `WHERE Parent OR Agreement = parentId ORDER BY Version_Number__c DESC, CreatedDate DESC LIMIT 1`.
4. Computes `newVersionNumber = sourceVersionNumber + 1`; source label = `"{Template} v{n} (Parent|Amendment)"`.
5. Builds clone payload:
   - `rateCard` — **all createable, accessible, non-calculated fields** on `Rate_Card__c` (via `getCloneableFieldNames`) minus `Id`, `Version_Number__c`, `CreatedDate`, agreement lookup, parent lookup.
   - `minimumCommitments`, `supportFees` — all cloneable fields minus the `Rate_Card__c` lookup.
   - `billingRules` — all cloneable fields minus lookup, with nested `tiers` (all cloneable fields minus `Billing_Rule__c`).

> Note: the LWC currently re-fetches config through `getRateCardConfiguration` instead of consuming the wrapper's `rateCard`/child maps, so the wrapper maps are effectively unused by the UI.

---

## 9. Save Flow (`handleSave`)

1. `validateForm()` — runs `reportValidity()`/`checkValidity()` on all `lightning-input, lightning-combobox, lightning-record-picker, lightning-checkbox-group`; shows validation toast on failure.
2. Edit mode with no unsaved changes → fires `close` without saving.
3. Builds JSON payloads:
   - **Commitments** (`minCommitmentsJson`): strips UI keys (`uiId`, category flags, `inventoryRequirementsList`), sanitizes dates, keeps rows having a category or target amount.
   - **Support fees** (`supportFeesJson`): strips `uiId`, keeps only enabled fees, sanitizes `Invoice_On__c`.
   - **Billing rules** (`billingRulesJson`): keeps rules with a `feeType`, maps `recordId`, sanitizes dates, resolves `flatTierPercentage` for percentage-rate rules, wraps as `{ BillingRulesFromLwc: [...] }`.
4. Rate card params include: agreement template, all setup/other fee values, `clonedFromRateCardId`, `clonedFromVersion`, `versionNumber`.
5. Routes to `createRateCard` or `updateRateCard` (Apex), then:
   - Edit mode → `loadExistingConfiguration()` refresh.
   - Create mode → navigates to the new Rate Card (or the `Rate_Cards__r` relationship page on a Quote).
   - Dispatches `getRecordNotifyChange` + `RefreshEvent`, then `close`.

### Backend (RateCardController + RateCardService)
- `createRateCard` → `RateCardService.provisionRateCard`:
  - Builds Rate Card (setup/other fee fields only set when their `*_Enabled__c` is true; sets `Cloned_From__c`, `Version_Number__c`).
  - Inserts Minimum Commitments, Support Fees, then Billing Rules + Fee Tiers (flat tier also writes `CPM_amount__c` / `Percentage_of_revenue__c`).
  - All wrapped in a **Savepoint** — rolled back on any failure.
- `updateRateCard` → `RateCardService.updateRateCard`:
  - Updates the Rate Card; **upserts** commitments & support fees (deleting ones no longer present); **deletes + recreates** billing rules and tiers.
- **Validation:** `validateUniqueFeeTypes` rejects duplicate `feeType` per Rate Card (`"Duplicate Fee Type found: … Each Fee Type can only be configured once per Rate Card."`).
- Apex maps `rate` (`CPM_Rate__c`) via `Decimal.valueOf`; the helper maps `FeeTier__c.Flat_Tier_Percentage__c`.

---

## 10. Data Loading & Options (Wires)

| Data | Source | Notes |
|---|---|---|
| Rate Card record | `getRecord` (`Rate_Card__c` fields) | Enables edit mode, sets template |
| Quote record | `getRecord` (`Quote.Agreement_Template__c`) | Sets template in builder mode |
| Section config | `getTemplateConfigurations(agreementTemplate)` | `showMinimumCommitment`, `showBillingRules`, `showFixedFees` |
| Existing config | `getRateCardConfiguration(rateCardId)` | rate card, commitments, fees, rules, tiers (used by edit + clone) |
| Fee types | `getFilteredFeeTypes(agreementTemplate)` | From `Fee_Configuration_Mapping__c` |
| Allowed tier types | `getAllowedTierTypes(agreementTemplate, feeType)` | From config mapping `Tier_Types_Allowed__c` |
| Rule names | `getRuleNamesFromRuleMapping(...)` | From `Rule_Mapping_Configuration__c`; adds `Other` if custom allowed |
| Default labels | `getDefaultLabels(agreementTemplate, feeType)` | Default Supply/Demand `Label_Mapping__c` |
| Agreement status | `getAgreementStatus(rateCardId)` | `Agreement__r.Status` for read-only lock |
| Picklists (wired) | `getObjectInfo` + `getPicklistValues` | See table below |

**Picklist options loaded via `@wire`:**
- `FeeTier__c.Billing_Frequency__c`
- `Rate_Card__c.Setup_Invoice_On__c`, `Other_Invoice_On__c`
- `Support_Fee__c.Invoice_On__c`, `Tier__c`, `Service_Type__c`
- `Minimum_Commitment__c.Commitment_Category__c`, `Period__c`, `Status__c`, `Direction__c`, `Inventory_Requirements__c`, `Scope__c`, `Spend_Type_Focus__c`
- `Billing_Rule__c.Rule_Name__c`, `Margin_Type__c`

---

## 11. Access Control / Read-Only

- **System Admin override:** custom permission `Manage_AdsWizz_Rate_Cards` (`isSystemAdmin`).
- **Locked statuses:** `In Execution`, `Pending Termination`, `Terminated` → `isReadOnly = true` for non-admins.
- Read-only disables all inputs/buttons and hides the footer.

---

## 12. Key Constants (rateCardHelper.js)

- Templates: `Amendment Agreement`
- Fee types: `Market Operator Margin`, `SSP Fee`
- Tier types: `Flat CPM`, `Flat Percentage`, `Discounted CPM Tiers`, `Incremental CPM Tiers`
- Margin types: `Sales Commission (% of Revenue)`, `Revenue Share (%)`, `Fixed Publisher Price (CPM)`
- Commitment categories: `Inventory-Based`, `Spend-Based`, `Fee-Based`
- Rule name: `Other`

---

## 13. Supporting Salesforce Objects

| Object | Used for |
|---|---|
| `Rate_Card__c` | Main record (Setup/Other fee + version + clone info) |
| `Minimum_Commitment__c` | Commitment rows |
| `Support_Fee__c` | Support fee rows |
| `Billing_Rule__c` | Billing rule rows |
| `FeeTier__c` | Tier rows under rules |
| `Label_Mapping__c` | Supply/Demand label record pickers |
| `Quote` | Agreement context + template + parent relationship |
| `Fee_Configuration_Mapping__c` | Template → sections/fee types/tier types config |
| `Rule_Mapping_Configuration__c` | Template+Fee Type → allowed rule names |
