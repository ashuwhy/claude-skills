---
name: payments
description: Selling paid content on the web beside a store app - what the store allows, the grant and refund flow, coupons, and proving it with a real payment. Use when adding checkout, a payment webhook, coupons or refunds, or deciding where a paid item is sold.
---

# Payments on the web, beside a store app

Each rule is a default with the failure that produced it. Store policy and gateway behaviour change; check the reason against the current terms before applying a rule. *(checked 2026-11)* marks the volatile ones.

## Where the sale happens

- **The app may say the item is sold on the website, in plain text. It may not link, button or open a webview to it** *(checked 2026-11, Google Play's payments FAQ)*. A tappable path to an outside purchase is a policy breach however small. Whether to accept that risk against the store's fee is the owner's call, written down, never assumed.
- **Sell only an item that has content.** An empty paid course is a refund waiting to happen. Users who got it free earlier keep access.
- **The app shows the price and the item's page; the site completes the sale.** The entitlement lives in the database, so one purchase unlocks the item on every client (see `supabase-backend`).

## Grant and revoke

- **Two paths grant, both idempotent.** The client confirms after checkout for speed, the gateway's webhook confirms for certainty. Either can arrive first or twice. Key every grant on the payment id.
- **Verify the signature on both paths** before anything is written. The grant writes with the service role, never through a client policy.
- **Log every step to an events table**: order created, payment seen, grant, refund, failure. Support questions are answered from it.
- **Revoke on the gateway's refund-processed event, not on a refund request.** A refund that fails must not lock a paying user out. A partial refund keeps access. A second payment for an item already owned is logged, not silently granted twice.
- **Grant and revoke take the same transaction-level lock, keyed on the payment id.** A replayed payment event during a refund reopened access that had just been closed.
- **Tick the refund and failure events in the webhook's settings** on the live account. A webhook that was never subscribed to them looks fine in tests and does nothing in production.

The webhook handler, in order:

1. Verify the signature on the raw body; refuse otherwise.
2. Write the event to the events table before acting, so a crash mid-way still leaves a record.
3. Take the lock for the payment id, then grant or revoke inside that transaction.
4. Return 2xx once the work is durable, and 4xx only for a request that can never succeed. A 5xx makes the gateway retry, which is what you want for a transient failure and exactly wrong for a permanent one.

## Coupons and prices

- **The server computes the price. The client only displays it.** Round to the smallest chargeable unit and cap at the list price: a percentage off a tiny price rounded up above it, and the order failed its own CHECK after the customer had paid. The gateway then retried the webhook for days.
- **Buy stays disabled while a code is being priced** (a visible "Checking code" state), and gives up after a few seconds. A fast tap was otherwise charged full price.
- **If the price changes between page load and charge** (a code applied, an admin edit), leave the order unpaid, show the new price, and require a second tap. Charging a number the buyer never saw is a chargeback.
- **A signed-out buyer's sign-in link carries the code** before it is validated, so it survives the round trip. Validate it again after sign-in.
- **Label the payment method by amount.** A zero-amount row is "free", not a gateway sale, or revenue reports and reconciliation show phantom sales.

## Proving it

Test mode proves the code path, not the account. Before announcing anything:

1. Make a real payment of the smallest amount the gateway takes, on the live account.
2. Watch the grant land on the app and the site.
3. Refund it fully and watch access go away through the webhook, not by hand.
4. Check the events table has a row for each step.

Done when that round trip passes once on production, and the events table shows it. The owner sets live gateway secrets, never an agent, and none is pasted into a chat or a repo file.
