# Data dictionary: `raw_data_20250708.zip`

**Dataset:** Replication Data for "The rank effect of trade on Brazil's foreign policy
political alignment with China" (Harvard Dataverse, version 1.1, released 2025-07-08).
The deposit carries the paper's earlier title; the current title is "The Foreign Policy
Impact of Trade-Based Status Gains: When China Overtakes the US as Top Trade Partner".

- **DOI:** <https://doi.org/10.7910/DVN/M97OCJ>
- **Code:** <https://github.com/mgaldino/red_trade>
- **File:** `raw_data_20250708.zip`, 1.09 GB (9.3 GB unzipped)
- **MD5:** `b60b3742aa0518d9d9b43dd9b0a2b6a4`
- **SHA-256:** `7d5536e528ed9383ac2f822089cd7b2138d778f91b8ca4191e8d932699de1af2`

The zip holds third-party source files exactly as downloaded. All variable construction
happens in the R code (`scripts/functions.R`, orchestrated by `_targets.R`).

## 1. Layout after unzipping

The archive unpacks into a folder named `raw data/` (with a space). The code expects that
folder at the root of the code repository and reads every file as
`here("raw data", ...)`.

```
raw data/
├── ITPDE_R03.csv                                   # bilateral trade by industry
├── dataverse_files-2/
│   ├── IdealpointestimatesAll_Jun2024.csv          # UNGA ideal points
│   └── Codebook-1.docx                             # codebook of the file above
├── release_2/
│   ├── release_2.1_1990_1999.csv                   # Dynamic Gravity Dataset
│   ├── release_2.1_2000_2004.csv
│   ├── release_2.1_2005_2009.csv
│   ├── release_2.1_2010_2014.csv
│   └── release_2.1_2015_2019.csv
├── GPI with sub-components_1816-2050_20241007.xlsx # Global Power Index
├── database-political-institutions-2015.csv        # DPI
├── global_leader_ideologies.csv                    # leader ideology
├── presidential_elections_dataset.dta              # not read by the code
└── GlobalElections_Codebook.pdf                    # not read by the code
```

## 2. File inventory

**`ITPDE_R03.csv`**: bilateral trade flows by industry.

- *Source:* USITC, International Trade and Production Database for Estimation, Release 3
  (ITPD-E-R03).
- *Unit:* exporter × importer × industry × year.
- *Coverage:* 1986–2022; 255 countries; 170 industries; 83,503,326 rows.
- *Role:* treatment; export-share covariates.

**`dataverse_files-2/IdealpointestimatesAll_Jun2024.csv`**: UNGA ideal-point estimates.

- *Source:* Bailey, Strezhnev & Voeten (2017), *Journal of Conflict Resolution*; Voeten,
  "United Nations General Assembly Ideal Points", Harvard Dataverse, doi:10.7910/DVN/LEJUQZ
  (June 2024 file).
- *Unit:* country × UNGA session.
- *Coverage:* sessions 1–78 (≈1946–2023); 11,238 rows.
- *Role:* outcome.

**`dataverse_files-2/Codebook-1.docx`**: codebook of the ideal-point file, from the same
source.

**`release_2/release_2.1_*.csv`** (5 files): dyadic gravity variables (geography, trade
agreements, GDP, population, etc.).

- *Source:* USITC, Dynamic Gravity Dataset, release 2.1.
- *Unit:* origin × destination × year.
- *Coverage:* 1990–2019; 1,869,850 rows in total.
- *Role:* covariate (trade agreement with the US).

**`GPI with sub-components_1816-2050_20241007.xlsx`**: Global Power Index and its
sub-components.

- *Source:* Global Power Index workbook, Frederick S. Pardee Center for International
  Futures, University of Denver (computed with the International Futures model, v. 8.31),
  version of 2024-10-07.
- *Unit:* country × year (wide format).
- *Coverage:* the file spans 1816–2050.
- *Role:* covariate (power gap to the US).

**`database-political-institutions-2015.csv`**: political institutions.

- *Source:* Database of Political Institutions, 2015 release (Cruz, Keefer & Scartascini;
  Inter-American Development Bank).
- *Unit:* country × year.
- *Coverage:* 1975–2015; 181 countries; 7,303 rows.
- *Role:* covariates (regime type).

**`global_leader_ideologies.csv`**: ideology of heads of government and leaders.

- *Source:* Herre (2023), "Identifying Ideologues: A Global Dataset on Political Leaders,
  1945–2020", *British Journal of Political Science*.
- *Unit:* country × year.
- *Coverage:* 1945–2020; 185 countries; 10,992 rows.
- *Role:* covariate (left head of government).

**`presidential_elections_dataset.dta`**: presidential election results and left/right
coding of candidates; 958 elections, 1945–2018. Not read by the current code.

**`GlobalElections_Codebook.pdf`**: codebook of the Global Elections Database (updated
October 2013). Not read by the current code.

The paper's main estimates (the synthetic difference-in-differences for Brazil and the
cross-country interactive-fixed-effects panel) use no covariates. Covariates enter only the
comparison specifications.

## 3. Variables read by the code, by file

Only the columns the code uses are listed. Each source's full codebook documents the
remaining columns.

### 3.1 `ITPDE_R03.csv` (ITPD-E, Release 3)

| Variable | Type | Description |
|------------|----|--------------------|
| `exporter_iso3` | string | Exporter, ISO 3166-1 alpha-3 code |
| `importer_iso3` | string | Importer, ISO 3166-1 alpha-3 code |
| `year` | integer | Calendar year |
| `trade` | numeric | Trade flow from exporter to importer, millions of current US dollars |
| `industry_id` | integer | Industry identifier (1–170) |
| `broad_sector` | string | `Agriculture` (28 industries), `Mining and Energy` (7), `Manufacturing` (118), `Services` (17) |

Columns not used: `industry_descr`, `flag_mirror`, `flag_zero`, `importer_name`,
`exporter_name`, `importer_iso3_dynamic`, `exporter_iso3_dynamic`.

**Treatment construction.** For each exporter and year, the code sums `trade` over
`Agriculture`, `Mining and Energy`, and `Manufacturing` (goods; `Services` excluded), drops
flows to the exporter itself, and ranks destination countries by these goods exports. The
treatment indicator marks the years in which China ranks first as the exporter's goods
export destination. The paper's research-design section states the additional duration and
sample rules of the cross-country panel.

**Export-share covariates.** `perc_trade_with_china` and `perc_trade_with_us` are exports to
China (or the US) divided by the exporter's total exports, summed over all four sectors.

### 3.2 `IdealpointestimatesAll_Jun2024.csv` (UNGA ideal points)

| Variable | Type | Description |
|------------|----|--------------------|
| `ccode` | integer | Correlates of War country code |
| `iso3c` | string | ISO 3166-1 alpha-3 code |
| `Countryname` | string | Country name |
| `session` | integer | UNGA session (1–78). The code sets `year = session + 1945`, following the source codebook; most votes of a session take place in the autumn of that calendar year |
| `NVotesAll` | integer | Number of votes used in the estimate |
| `IdealPointAll` | numeric | Ideal-point estimate (Bailey, Strezhnev & Voeten 2017), mean 0 and standard deviation 1 |
| `QO%All`, `Q5%All`, `Q10%All`, `Q50%All`, `Q90%All`, `Q95%All`, `Q100%All` | numeric | Quantiles of the posterior distribution of the ideal point (`QO` is the source's spelling of Q0). `Q50%All` is the posterior median |
| `USAgree`, `RUSSAgree`, `BrazilAgree`, `ChinaAgree`, `IndiaAgree`, `IsraelAgree` | numeric | Voting agreement with the named country, 0–1; abstention counts as half agreement |

**Outcome construction.** `abs_distance_china` = |`Q50%All` of the country − `Q50%All` of
China| in the same session. `abs_distance_usa` is the same distance to the United States.
The outcome uses the posterior median (`Q50%All`).

### 3.3 `release_2/release_2.1_*.csv` (Dynamic Gravity Dataset, release 2.1)

| Variable | Type | Description |
|------------|----|--------------------|
| `year` | integer | Calendar year |
| `iso3_o`, `iso3_d` | string | Origin and destination, ISO 3166-1 alpha-3 code |
| `agree_pta_goods`, `agree_fta`, `agree_eia`, `agree_cu`, `agree_fta_eia`, `agree_cu_eia` | 0/1 | Trade-agreement indicators: preferential agreement covering goods, free-trade agreement, economic integration agreement, customs union, and their combinations |

**Covariate construction.** `us_trade_agreement` = 1 if any of the six indicators equals 1
for the dyad with the United States as destination, 0 otherwise (missing counts as 0).
Missing code in the source: `-999`.

### 3.4 `GPI with sub-components_1816-2050_20241007.xlsx` (Global Power Index)

The code reads only the sheet `Global Power Index`, which has years in rows and countries in
columns (column names are country names). The other 45 sheets hold the sub-components and
the weighting notes; the sheet `READ ME` describes the calculation.

| Variable | Type | Description |
|------------|----|--------------------|
| `gpi` | numeric | Global Power Index of the country in that year |

**Covariate construction.** Country names are converted to ISO3 codes; historical polities
(e.g., Baden, East Germany, Yugoslavia) are dropped. `us_power_gap` = |GPI of the United
States − GPI of the country| in the same year.

### 3.5 `database-political-institutions-2015.csv` (DPI 2015)

| Variable | Type | Description |
|------------|----|--------------------|
| `ifs` | string | Country code (IFS three-letter code; the code recodes `ROM` to `ROU` to match ISO3) |
| `year` | integer | Calendar year |
| `system` | integer | Political system: 0 = presidential, 1 = assembly-elected president, 2 = parliamentary |
| `military` | integer | 1 if the chief executive is a military officer |

**Covariate construction.** `inst_parliamentary` = 1 if `system == 2`; `inst_military_exec` =
1 if `military == 1`. Because DPI ends in 2015, values are carried forward within country to
2020. Missing code in the source: `-999`.

### 3.6 `global_leader_ideologies.csv` (Herre 2023)

| Variable | Type | Description |
|------------|----|--------------------|
| `country_code_cow` | integer | Correlates of War country code |
| `year` | integer | Calendar year |
| `hog` | string | Name of the head of government |
| `hog_ideology` | string | Ideology of the head of government's party: `leftist`, `centrist`, `rightist`, `none`, `no information`, `not applicable` |
| `hog_left`, `hog_center`, `hog_right` | 0/1 | Dummies for the categories above |
| `hog_party` | string | Party of the head of government |

**Covariate construction.** `hog_left` enters the comparison specifications. COW codes are
mapped to ISO3 with the `cow2iso` table (see section 4).

### 3.7 Files not read by the code

`presidential_elections_dataset.dta` (958 elections, 1945–2018; variables include vote
margins, left/right coding of the top four candidates, and electoral-system indicators) and
`GlobalElections_Codebook.pdf` are in the deposit but no current analysis reads them.

## 4. Inputs outside this deposit

The code obtains the following inputs elsewhere:

| Input | How the code obtains it | Variables |
|--------|-----------|-------------|
| World Bank World Development Indicators | API call (`wbstats`) | `PA.NUS.FCRF` (exchange rate), `SP.POP.TOTL` (population), `GC.TAX.TOTL.GD.ZS` (tax revenue, % GDP), `NY.GDP.MKTP.CD` (GDP, current US dollars), `NY.GDP.MKTP.KD` (GDP, constant US dollars), `NY.GDP.MKTP.KD.ZG` (GDP growth); country coordinates for distances to Washington and Beijing |
| Global Macro Database (version 2025_06) | R package `globalmacrodata` | `rGDP`, `CA_GDP` (current account, % GDP), `govdef_GDP` (government deficit, % GDP), `SovDebtCrisis` |
| COW-to-ISO3 mapping | `cow2iso.csv` from <https://github.com/leops95/cow2iso> | `cow_id`, `iso3` |
| UN roll-call votes (Brazil–China vote-level analysis) | `unvotes` R package 0.3.0, archived in the repository at `data/raw/unvotes/` | — |
| *Folha de S.Paulo* headlines mentioning China | Scraped from the newspaper's search page; the raw text is not redistributed. The classified derivative ships with the repository (`data/folha_classificado.rds`) | — |

Inputs the project added after July 2025, such as the UNGA-DM ideal points (Fjelstul, Hug &
Kilby) used in a measurement-robustness check, are not in this deposit.

## 5. Conventions

- **Country identifiers.** The analysis joins every source on `iso3c` (ISO 3166-1 alpha-3) and
  `year`. Sources coded in COW (`global_leader_ideologies.csv`) or IFS codes (DPI) are
  converted as described above.
- **Missing values.** DPI and the Dynamic Gravity Dataset code missing values as `-999`; the
  code converts them to `NA`.
- **Years.** UNGA sessions are converted to calendar years with `year = session + 1945`. The
  analysis window starts in 1990.
- **Currency.** ITPD-E trade values are in millions of current US dollars.
