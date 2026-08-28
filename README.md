# Internet Penetration in West Africa, 2010–2019

**SOUTECH Ventures — Intern Cloud Programme, Project 02 (Data track)**
Author: Favour Uzoma

**Live dashboard:** https://lookerstudio.google.com/reporting/49562c75-65a8-4718-92c8-5dc28087ba26

---

## 1. The question

> How has internet penetration in Nigeria changed over the last decade, and how does it compare with Ghana, Kenya and South Africa?

## 2. The answer

**Ghana overtook Nigeria.** In 2010 Nigeria had the higher internet penetration of the two — 11.5% of the population against Ghana's 7.8% — but by 2019 Ghana had reached 53.0% while Nigeria stood at 33.6%, leaving Nigeria 19.4 percentage points behind a country it had led nine years earlier.

| Country | 2010 | 2019 | Change |
|---|---:|---:|---:|
| Ghana | 7.8% | 53.0% | +45.2 pp |
| South Africa | 24.0% | 68.2% | +44.2 pp |
| Nigeria | 11.5% | 33.6% | +22.1 pp |
| Kenya | 7.2% | 22.6% | +15.4 pp |

Ghana recorded the largest gain over the period, narrowly ahead of South Africa. South Africa had the highest penetration in both years and led throughout. Kenya grew least and finished lowest. Nigeria's gain of 22.1 percentage points placed it third of the four, despite starting ahead of two of them.

This describes what the data shows, not why. The figures do not explain the divergence, and this analysis does not attempt to.

## 3. The dataset and why I chose it

- **Source:** `bigquery-public-data.world_bank_wdi.indicators_data`
- **Indicator:** `IT.NET.USER.ZS` — Individuals using the Internet (% of population)
- **Publisher:** World Bank, World Development Indicators
- **Period analysed:** 2010–2019
- **Countries:** Nigeria, Ghana, Kenya, South Africa

I chose this indicator because it is defined and collected the same way across all four countries, which is what makes a comparison between them meaningful. A dataset where each country measures a different thing can be displayed side by side but cannot honestly be compared.

## 4. Architecture

```
bigquery-public-data.world_bank_wdi        (Google-hosted, read-only, US multi-region)
              |
              |  SQL: 1 indicator, 4 countries, 3 named columns
              v
pj2-favour.soutech_analysis.internet_penetration_west_africa
              |   (my own saved table, ~40 rows)
              v
      Looker Studio report  --->  public link, owner credentials, no sign-in
```

**Why the saved table exists rather than pointing Looker Studio at the public dataset.** Two reasons, one performance and one security:

1. **Performance and cost.** Every chart render would otherwise re-query the public dataset. BigQuery's job history confirms Looker Studio issues its own queries automatically — eight of them in a six-minute window during testing — and every one reads the 40-row saved table instead. See section 7.
2. **Security.** The report must run on owner credentials for anonymous viewers to see any data at all, which means whatever the data source points at becomes readable through the public report. Pointing it at a small, purpose-built aggregate table means the report exposes exactly the rows I intended to publish and nothing else. That is least privilege applied to a dashboard.

## 5. GCP services used

| Service | Role here |
|---|---|
| BigQuery | Hosts the public dataset, runs the analytical SQL, stores my saved result table |
| Looker Studio | Connects to the saved table and serves the published dashboard |
| Cloud Shell | Browser terminal used for `gcloud` / `bq` setup |

No Compute Engine, Cloud SQL, GKE, Cloud Armor, Cloud CDN, or reserved static IPs. No paid service was enabled at any point.

## 6. The SQL, clause by clause

Full file: [`queries/analysis.sql`](queries/analysis.sql)

```sql
SELECT
  country_name,
  year,
  ROUND(value, 2) AS internet_users_pct
FROM `bigquery-public-data.world_bank_wdi.indicators_data`
WHERE indicator_code = 'IT.NET.USER.ZS'
  AND country_name IN ('Nigeria', 'Ghana', 'Kenya', 'South Africa')
  AND year BETWEEN 2010 AND 2022
  AND value IS NOT NULL
ORDER BY country_name, year;
```

- `SELECT country_name, year, ROUND(value, 2)` — three named columns, never `SELECT *`. BigQuery is a columnar store, so columns I do not name are never read and cost nothing.
- ``FROM `...` `` — backticks are required around a fully qualified BigQuery table path.
- `WHERE indicator_code = 'IT.NET.USER.ZS'` — the WDI table stacks thousands of indicators in one long table. This filter is what keeps the scan small; without it I would be reading every development indicator the World Bank publishes, for every country, for every year.
- `AND country_name IN (...)` — narrows from every country to the four being compared.
- `AND year BETWEEN 2010 AND 2022` — the window I asked for. The data itself stops at 2019; see limitations.
- `AND value IS NOT NULL` — drops non-reported rows. I checked what this removed rather than dropping them silently.
- `ORDER BY country_name, year` — puts the time series in order.

## 7. Cost

- **Bytes processed by the main query:** 353.85 MB
- **Free tier:** 1 TiB of query processing per month
- **On-demand rate outside the free tier:** approximately $6.25 per TiB scanned (US multi-region)
- **Notional cost of this query:** 353.85 MB is 0.000337 TiB, which at $6.25/TiB is **$0.0021** — about a fifth of a US cent
- **Share of the monthly free allowance used:** 0.034%
- **Actual cost:** $0.00

BigQuery bills a 10 MB minimum per query, so very small queries cost more than their raw size suggests. This one is well above that floor.

**Cost discipline practised.** Three named columns rather than `SELECT *`, since BigQuery is columnar and unnamed columns are never read. The `indicator_code` filter does the heavy lifting — the WDI table holds every World Bank development indicator in one table, so filtering to a single indicator first is what kept this in megabytes rather than gigabytes. The byte validator was checked before running. Schema discovery used `INFORMATION_SCHEMA`, which is billed at zero bytes.

**The saved table as a cost control.** BigQuery's job history shows Looker Studio issuing its own queries automatically each time a chart renders — eight in a six-minute window during testing, each of the form `SELECT clmn0_, SUM(clmn1_) FROM ...`. Every one reads the 40-row saved table rather than the public dataset. Connecting Looker Studio directly to `bigquery-public-data.world_bank_wdi` would have sent each of those against the full indicators table, on every dashboard load, drawing on allowance shared across the whole cohort.

## 8. Security posture

- No credentials, tokens, API keys or service account JSON files in this repository, and none were created.
- `.gitignore` excludes `*.json`, `*.pem`, `*.key`, `.env` and credential files as a standing default, even though none exist.
- The dashboard is deliberately public **read-only**. Nothing is publicly writable.
- The report's data source points at my own ~40-row aggregate table rather than a broad dataset, so owner credentials expose only the rows intended for publication.
- Work was done in `pj2-favour`, my own project, entirely separate from `soutech-cloudproject` (726844936440) where colleagues' resources including STUDENT-MGMT-VM live. No shared resource was read, modified or deleted.
- No paid or network-exposed service was enabled, so there is no attack surface beyond the read-only report.

## 9. Limitations

**The data stops at 2019.** The indicator had no values after 2019 for these countries at the time of analysis. This is a reporting lag in the source — countries report to the ITU, the ITU compiles, the World Bank publishes, and BigQuery holds a snapshot of that — not a gap introduced by my filtering. The analysis window is therefore 2010–2019, not the 2010–2022 the query requests.

**What the indicator actually measures.** `IT.NET.USER.ZS` is the share of individuals who used the internet in the last three months, largely from household surveys and national regulator returns. It is self-reported usage. It says nothing about connection speed, affordability, how often someone gets online, or whether access is shared between several people.

**Comparability.** National statistical offices differ in survey method, and the World Bank has revised collection guidance over this period. Cross-country comparison here is indicative, not exact.

**Interpolated lines.** Where a country did not report in a given year, the chart draws a straight line across the gap. That line is the charting software's invention, not a measurement.

**Correlation is not causation.** Where country lines move together or diverge, this dashboard shows only that they did so. It identifies no cause, and the finding in section 2 makes no causal claim.

## 10. What broke, and how I fixed it

**The project named in the brief did not exist for my account.** The assignment specified `soutech-02-data`; `gcloud projects describe soutech-02-data` returned *The caller does not have permission (or it may not exist)*. Rather than guessing or waiting on an access request, I ran `gcloud projects list` to see what my account could actually reach, which showed my real project was `pj2-favour` (638563705908). Diagnosing rather than working around it was the right call — the alternative was building in a project that wasn't mine.

**BigQuery dataset location versus Compute Engine region.** The programme rule is "always `us-central1`", but that rule governs Compute Engine and free-tier eligibility. BigQuery locations are a different concept, and the public dataset lives in the `US` multi-region. Since BigQuery cannot query across locations, my dataset had to be created with `bq --location=US`. Applying the region rule literally here would have produced *Dataset not found in location us-central1* on every query.

**Placeholders in commands.** I pasted `YOUR_USERNAME` and `PROJECT_ID` literally into the terminal several times before recognising that ALL-CAPS tokens in documentation are blanks to be filled, not text to be run. Noting it because it is the kind of mistake that only gets made once.

**GitHub password authentication is no longer supported.** `git clone` over HTTPS prompted for a password and then rejected it — GitHub removed password auth for git operations in 2021 and now requires a personal access token or browser-based auth. Rather than set that up under time pressure, I published this repository through GitHub's web interface, which needs no credentials. I intend to set up token authentication properly outside the deadline.

**"Invalid dimensions" after changing a field type.** I changed `year` from a date type to a number so that filters would compare it numerically. That broke the time series chart, which requires a date/time dimension by design. The underlying lesson is that in Looker Studio the chart type constrains which field types it accepts, so changing a field can break charts elsewhere in the report. I reverted `year` to a date and dropped the year filter entirely, using `MAX` aggregation on the comparison chart instead — which removed the need for the filter that started the problem.

**The intended 2022 endpoint did not exist.** I discovered mid-build that the data stops at 2019, and retitled the report and relabelled the charts rather than leaving a claim I could not support.

**Time overrun.** The build took considerably longer than the ninety minutes allowed, and most of the lost time went to the terminal — which this project never required, since BigQuery, Looker Studio and GitHub all work fully in a browser. The lesson I am taking from it: when a tool fights you and it is not on the critical path, drop it and take the simpler route. Publish first, polish second.

---

## Repository layout

```
.
├── README.md
├── .gitignore
└── queries/
    └── analysis.sql
```

## Reproducing this

```bash
gcloud config set project pj2-favour
bq --location=US mk --dataset pj2-favour:soutech_analysis
# run queries/analysis.sql in the BigQuery console
# SAVE RESULTS > BigQuery table > soutech_analysis.internet_penetration_west_africa
# connect Looker Studio to that table
# set the data source to Owner's credentials, then share as Anyone with the link
```

---

**Data source:** World Bank, World Development Indicators, accessed via Google BigQuery public datasets (`bigquery-public-data.world_bank_wdi`). Licensed CC BY 4.0.
