# LeaseSnap — App Store Connect Submission & Monetization Guide

Aligned 100% with [`LeaseSnap.storekit`](../LeaseSnapApp/Resources/LeaseSnap.storekit), [`ASO_METADATA.md`](ASO_METADATA.md), [`REVIEW_NOTES.md`](REVIEW_NOTES.md), and [`IAP_Review_Screenshot.png`](IAP_Review_Screenshot.png).

## 1. Shared Developer Account Advantage
- Same Apple Developer account (`zhangjie00712`) as **SnapAfter** → **zero extra \$99 fee**, and your **15% App Store Small Business Program** commission + **W-8BEN 10% US treaty withholding** + **WorldFirst / CMB bank payout** apply automatically to **LeaseSnap** too!

## 2. Subscription Group & 3 IAP Products
- **Subscription Group:** `LeaseSnap Pro`
- **Review Screenshot for all 3:** [`IAP_Review_Screenshot.png`](IAP_Review_Screenshot.png) (`1290×2796`)

| Product ID | Type | Base USD | Trial |
| --- | --- | --- | --- |
| `io.github.zhangjie00712.leasesnap.pro.annual` | Auto-Renewable (1 Year) | `\$29.99/yr` | `7-Day Free Trial` |
| `io.github.zhangjie00712.leasesnap.pro.monthly` | Auto-Renewable (1 Month) | `\$5.99/mo` | None |
| `io.github.zhangjie00712.leasesnap.pro.lifetime` | Non-Consumable (One-Time) | `\$49.99` | — |

> **Critical:** Attach ALL 3 IAP products to the `1.0.0` version submission page before clicking **Submit for Review**.

## 3. Core App Store Connect Fields
| Field | Value |
| --- | --- |
| **Bundle ID** | `io.github.zhangjie00712.leasesnap` (iPhone-only — zero iPad screenshots!) |
| **Primary / Secondary Category** | `Business` / `Utilities` |
| **Age Rating** | `4+` |
| **Export Compliance** | `No` (uses only Apple `CryptoKit` SHA-256 hashing for report tamper seal — exempt) |
| **App Privacy Label** | `Data Not Collected` |
| **Privacy Policy URL** | `https://zhangjie00712-eng.github.io/leasesnap/privacy.html` |
| **Support URL** | `https://zhangjie00712-eng.github.io/leasesnap/support.html` |
| **Marketing URL** | `https://zhangjie00712-eng.github.io/leasesnap/` |
| **Copyright** | `© 2026 LeaseSnap` |

## 4. Ongoing Retention Levers (Zero Code Change in ASC)
1. **Retention Messaging** on `LeaseSnap Pro Annual`: show `"Keep every lease sealed — renew at \$19.99/yr (33% off)"` when canceling.
2. **Win-Back Offers**: target lapsed annual landlords >30 days with `\$19.99` first year back.
3. **Cross-Promotion Flywheel**: **SnapAfter** (cleaners/detailers) ↔ **LeaseSnap** (landlords/Airbnb hosts) share the exact same turnkey turnover audience at \$0 ad cost.
