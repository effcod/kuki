# Rešerše: Lauren Tan (poteto), tým SpaceXSI / Grok Bot a příbuzné metodiky

Datum: 2026-12-28. Stav: dokončeno, vstup pro `proposal.md` a `plan.md`.

## 1. Zdroje — co jsme stáhli a co v nich je

| # | Odkaz | Co to je | Co jsme zjistili |
|---|---|---|---|
| 1 | https://ai.engineer/code/2026/talks/lauren-tan | Oficiální stránka talku *"All Code Is Slop (Except Mine)"* (AI Engineer Code Summit, 11. 11. 2026) | Shrnutí talku po sekcích + **full transcript** ke stažení: https://ai.engineer/api/code/reading-download/transcripts/lauren-tan.md |
| 2 | https://www.youtube.com/watch?v=O_zcc6Xl12g | Video talku (~17,5 min; v záznamu dne 1:01:02–1:18:38, odkaz v bodě 1) | Primární zdroj čísel a pyramidy |
| 3 | https://paulkuo.tw/en/articles/agent-mistakes-into-checks | Paul Kuo: *"3,000 PRs a Month Requires Groundwork"* (EN; čínský originál `/articles/agent-mistakes-into-checks`) | **Nejlepší sekundární analýza**: pyramidu ověřuje proti přepisu, rozebírá, co se ve virálních příspěvcích vytratilo (6 měsíců příprav, co přesně znamená 0,5 % revertů, že „90 % multi-agent" je z jiné domény) |
| 4 | https://paulkuo.tw/ | Osobní web Paula Kua (AI governance, de-AI metoda) | Další příbuzné články: „Automate Anything with Grok Bot", „How to Hand Claude Code Bigger Work Without Losing Control", „Who Audits the Auditors?", de-AI metoda; autor si sám protřídil 74 opravných poznámek podle pyramidy |
| 5 | https://github.com/poteto/noodle | **Veřejný repozitář Lauren Tan** — open-source agent-orchestrační framework (Go), „skills as the only extension point" | Reálná podoba jejího týmového systému: kitchen brigade, `brain/principles/`, quality gate, Verification sekce v každé fázi plánu — viz §3 |
| 6 | https://github.com/poteto/brainmaxxing | Druhý veřejný repo poteto (Obsidian brain + agents skills) | Stejná struktura principů/skills jako noodle |
| 7 | https://mitchellh.com/writing | Blog Mitchella Hashimota | Termín **Harness Engineering** zavedl on (únor 2026, „Agents = Model + Harness") — viz §4 |
| 8 | https://martinfowler.com/articles/harness-engineering.html a `/exploring-gen-ai/harness-engineering-memo.html` | Fowler/Böckeler: *Harness engineering for coding agent users* | Postroj = guardrails + **feedback sensors** + iterativní vylepšování postroje |
| 9 | https://ghuntley.com/answer/ | Geoffrey Huntley: *"The answer to AI is engineering"* (AI DevCon NY, 11/2026) | **Backpressure** („don't let the loop close"), zákaz domain coupling přes hooky/statickou analýzu, **capability removal** (git bez force-pushu), jeden zdroj pravdy (Nix/devenv), sandbox pro agenty |
| 10 | https://ghuntley.com/agony/ | Huntley: *"automatically verifying software via loops of agony"* | Property-based testing jako hlavní zbraň: **Hegel** (backend) a **Bombadil** (UI) od Antithesis, property catalog, chaos/„agony box"; Pozn.: Lauren Tan v talku říká, že **Bombadil používá i Grok Bot na UI testy** |
| 11 | https://ghuntley.com/pressure/ a `/loop/` | Huntley: *"Don't waste your back pressure"*, *"Everything is a Ralph loop"* | Původ pojmu **Ralph Wiggum** (agent, který opakuje stejnou chybu) a backpressure |
| 12 | https://teamday.ai | Produkt „AI tým" (Claude/Codex na serveru) | Vzor kultury důkazů: každou práci kontroluje druhý AI zaměstnanec, zveřejňují počet vad nalezených v review („PROOF, NOT PROMISES") |
| 13 | https://torchtree.com | AI/tech zpravodajský web | Kontext (DeepSeek Harness, agent tooling, MITNC licence) — pro metodiku okrajové |
| 14 | https://xiaohu.ai | — | **Nepodařilo se načíst** (žádný extrahovatelný obsah) — doplnit později ručně |

## 2. Lauren Tan a tým SpaceXSI / Grok Bot — klíčová zjištění

- **Kdo je:** Lauren Tan (nick *poteto*), Principal Engineer ve SpaceXSI (nástupce xAI), core tým **Grok Bot** (AI-spoluhráč, desktop klient v Electronu). Dříve Meta React core (React Compiler), krátce Cursor.
- **Čísla z talku (self-reported, ne kontrolovaný experiment):** ~3 000 PR za měsíc osobně; ~11 000 PR/měsíc celý tým; 227 lidí přispělo alespoň jedním PR (říjen); release stabilního klienta ~1× denně; revert rate ~0,5 % (**jen reverted PRy** — bugy opravené dalším PR se nepočítají). Před tím **~6 měsíců „environment engineeringu"**. Čísla bez toho nejsou přenositelná.
- **Obrácená pyramida důvěry (Poteto Pyramid)** — kam uložit opravu chyby agenta, od nejširší vrstvy:
  1. **Kód sám** — API design, architektura, refactoring (chybu znemožnit designem).
  2. **Deterministické kontroly** — lint, typy, kompilátor, testy (nezávislé na úsudku modelu).
  3. **Verifikace** — runtime (agent si kód sám spustí a otestuje) + formální (TLA+, Lean, property testy).
  4. **Próza** — AGENTS.md, rules, skills (jen co vyžaduje úsudek).
  5. **Human review** — nad artefakty, ne nad diffem; špička = nejdražší vrstva.
- **Konkrétní techniky:**
  1. **Zákaz API vyžadujících nuance**: v jejich frameworku **Dune** je `useEffect` zakázaný v produktovém kódu (jen uvnitř Dune API). „Anything that requires nuance to use well often leads to slop." Třída chyb od té doby v review neexistuje.
  2. **Adresáře + lint jako hranice**: `electron-main/` a `electron-renderer/` jako top-level adresáře, cross-importy zakázané dependency analyzerem a lintem (agent v Cursoru importoval main-process kód do rendereru → jank).
  3. **Zákaz ~99 % komentářů**: komentář je „permission slip" pro workaround a není vymahatelný; agenti jím obhajovali `setTimeout`/`requestAnimationFrame` záplaty. Místo komentáře **lint s hláškou, která navede na root cause**.
  4. **Smyčka Mistake→Check**: „Every time we correct our agents, it turns into one of these deterministic checks, or we think about how to categorically eliminate that problem through better API design." Pořadí: lint proti novým výskytům → **uklidit staré výskyty** (jinak je agent zkopíruje jako zavedený vzor — „garden" metafora) → silná verifikace.
  5. **Review = artefakty**: videa, screenshoty, diagramy, výsledky formální verifikace. Agent si aplikaci sám spustí a ovládá přes **Chrome DevTools Protocol**; tým má **feature map** (slovník funkcí z pohledu uživatele) a custom CLI + driver (znovupoužitelné, testovatelné, šetří tokeny).
  6. **`pstack`** (Poteto Stack) = její plugin/skill pack, mj. skill **state chart** (vizualizace stavových automatů z pohledu uživatele — na review vedle videa).
  7. **Ekonomika:** většina tokenů jde na verifikaci, ne generování (kolegyně Cindy Sridharan: ~70 % denních tokenů).
  8. **Vnější smyčka až po vnitřní:** po každém releasu Grok Bot spustí Cursor projekt, který fuzzuje celý build jako skutečný uživatel, najde bug, otevře fix-PR a **automerguje ho**. „If your inner coding loop produces slop, automating that loop just produces more slop." Až když „není co reviewovat", může agent mergovat většinu PR sám.
- **Noodle (veřejný kód jejího systému):**
  - **Kitchen brigade:** Chef (člověk, strategie) → Sous Chef (scheduler agent) → Taster (quality gate — *každé jídlo projde přes pass*) → Cook (pracuje, deleguje subagenty) → Mise (deterministický Go kód, **ne agent**).
  - **`brain/principles/`**: `prove-it-works` (ověř reálnou věc, ne proxy), `trust-the-output-not-the-report` (kontroluj diff, ne shrnutí agenta), **`encode-lessons-in-structure`** (*„Can this be a lint rule, script, metadata flag, or runtime check? If yes, encode it structurally and skip the brain note."*), `subtract-before-you-add`.
  - **Každá fáze plánu má povinnou sekci `Verification`** (Static: build/test/vet/grep invariantů + Runtime: spustit a ověřit chování).
  - **Quality skill** (Taster): scope check (`git diff --stat` proti plánu), `go vet`/`go test`, principy, **test evidence** (nové chování = nový test; testy tvrdí výsledky, ne implementaci).
  - **Adversarial review běží na opačném modelu** (recenzent nesmí být subagent vlastního modelu).
  - **Model routing:** mechanická implementace → codex/spark; úsudek/plán/review → opus.

## 3. Příbuzné metodiky — co se shoduje a co přinášejí navíc

- **Harness Engineering (Mitchell Hashimoto, únor 2026):** „Agents = Model + Harness" — konkurenční výhoda není model, ale postroj kolem něj. Fowler/Böckeler doplňují: postroj = guardrails + **feedback sensors** + **iterativní vylepšování postroje** (každá chyba agenta je požadavek na postroj). Shoda s Poteto: kvalita = vlastnost prostředí, ne modelu.
- **Backpressure / Ralph Wiggum (Geoffrey Huntley):**
  - *"Don't let the loop close on bad code"* — backpressure se dá vyinženýrovat: pre-commit/pre-push hooky (`prek`), statická analýza „this domain must never be coupled to that domain" (přesně jako Dune cross-import ban).
  - *"The best way to stop a model from doing something is to remove its ability to do it"* — capability removal na systémové úrovni (jeho příklad: git bez force-pushu přes Nix overlay).
  - **Property-based testing** (Hegel backend / Bombadil UI od Antithesis) jako levná náhrada formálních metod: properties typu „zákazník je refundován nejvýše jednou" + property catalog + chaos/agony box; agenty k psaní properties navádějí skills.
  - **Jeden zdroj pravdy** prostředí (dev = CI = sandbox = prod image), sandbox pro agenty (sudo ano, ale jen v throwaway VM).
- **Parse, don't validate (Alexis King):** totéž z druhé strany — API má chybu znemožnit typem, ne ji validovat.
- **Deterministic verification loops (Claude Code / Cursor / teamday):** test-first, plány, checkpoints, druhý agent jako kontrola, zveřejňované důkazy místo slibů.

**Shoda všech:** chyba → deterministická kontrola → lépe design, který chybu vyloučí → text až poslední; review nad důkazy, ne nad diffem.
**Co navíc:** Hashimoto (postroj je sám produkt), Fowler/Böckeler (senzory + iterace postroje), Huntley (odstranění capability, sandbox, PBT napříč systémem, jedna pravda prostředí).

## 4. Smyčka „Mistake → Check" (kanonický postup)

1. Agent udělá chybu → zaznamenat (log oprav).
2. Lze ji chytit **deterministicky** (lint/test/typ/skript)? Ano → implementovat **s hláškou, která vede k root cause** (ne k záplatě).
3. Lépe: lze chybu **znemožnit designem** (zúžit API, zakázat import, odebrat capability)? Ano → refactor.
4. **Vyčistit existující výskyty** ant-patternu, ať ho agent nekopíruje.
5. Teprve když 2–4 nejde (vyžaduje úsudek): textové pravidlo. Pravidelně auditovat prózu zpět do kódu.
   - Reference: Paul Kuo protřídil 74 svých opravných poznámek → 17 smazatelných, 23 převoditelných na checky, 34 musí zůstat prózou (úsudek/oprávnění/hlas).

## 5. Omezení rešerše

- Čísla (11 000 PR, 0,5 %) jsou **self-reported z pódia** — žádné nezávislé ověření, oficiální stránka talku to sama uvádí jako „team-reported, not a controlled experiment".
- „90 % multi-agent > single-agent" je z výzkumné domény (Anthropic research benchmark), ne z programování — nepřenášet.
- `xiaohu.ai` se nepodařilo načíst.
- Huntleyho postupy jsou svázané s Nix/Antithesis — přebíráme principy (backpressure, capability removal, PBT), ne nástroje.

## 6. Doplňkový sken (2. kolo, 2026-12-28)

Sken dalších projektů/metodik prokazatelně škálujících AI automatizaci; dva zdroje šly do hloubky.

| # | Odkaz | Co to je | Co jsme zjistili | Relevance pro nás |
|---|---|---|---|---|
| 15 | https://aws.amazon.com/blogs/devops/building-a-gated-review-pipeline-for-ai-coding-agents-on-aws/ | AWS: **gated review pipeline** — 6 kontrol pro AI coding agenty (Kiro) | **Nejbližší publikovaná analogie naší roadmapy v9/v10.** Evidence: Faros AI (10k vývojářů): +98 % PR, ale review čas +91 % — úzké hrdlo se přesunulo na review; studie 1,02 M PR: „AI review zrychluje rozhodnutí, nezlepšuje kvalitu — záleží na zapojení lidí a agentů". Šest kontrol: (1) standardy z jednoho zdroje, (2) deterministické gates s agent self-correct loopem, (3) AI review jako **panel** (každý seat čistý kontext, jiná modelová rodina než autor), (4) **deterministická policy gate** nad strukturovanými findings (OPA/Cedar), (5) lidský úsudek nad pretriagovanou změnou, (6) post-merge verifikace. **Risk tiers T1–T3 přidělené deterministicky z toho, čeho se změna dotýká** (ne z autorovy deklarace); suppression/noqa/skipped testy v agent commitu = eskalace rizika; remediation agent má bounded loop (cap pokusů, token budget, wall-clock); branch protection maže approvals po nových commitech. Metriky: defect escape rate, rework rate, **finding acceptance rate per seat, panel recall, changeset size drift, cost per accepted finding**. Postupný náběh: baseline → deterministic gates → **advisory panel (neblokuje, měří se)** → policy gate → testy/ops; auto-merge až u týmů s dlouhodobou důvěrou. | **VYSOKÁ.** → návrhy úprav naší roadmapy (k potvrzení): v9 bounded loop + „suppression v agent commitu = eskalace"; v10 risk-tiered autonomie + AI review nejdřív advisory, blokuje až po změřené spolehlivosti; v0 metriky rozšířit o acceptance rate a changeset drift |
| 16 | https://arxiv.org/abs/2609.00006 (+ HTML: https://arxiv.org/html/2609.00006v1) | **Harness Engineering survey** (Wavestone AI Lab): zdrojáková anatomie 11 produkčních harnessů (Claude Code, Codex, Gemini CLI, Mistral Vibe, OpenHands, Aider, Mini-SWE-Agent, Hermes, Pi, OpenCode, OpenClaw), 7 kanonických subsystémů, 13 pozorování, 29 vzorů, 18 doporučení | Klíčové nálezy: **(a)** žádný produkční harness nepoužívá agentic framework (LangChain/LangGraph/AutoGen/…) ani RAG nad kódem — všude hand-rolled smyčky + deterministické vyhledávání (ripgrep/tree-sitter/glob/Markdown kontext); **(b)** „behavioral policy migruje z prompt prózy do konfigurace" (Codex přesunul no-commit a anti-gold-plating z promptů do feature flagů) — přesně naše Prose→Code; **(c)** skills (SKILL.md) předběhly MCP (9/11 vs 8/11) — formát `SKILL.md` v `.agents/skills/` je de facto standard; **(d)** mikrovzory k zapůjčení: **verify-on-stop guard** (Hermes: turn, který změnil kód bez čerstvého verifikačního důkazu, nesmí skončit odpovědí), levné stuck-detection caps (tucet řádků), anti-gold-plating direktivy konvergují napříč 6 nezávislými systémy, read-before-edit, prompt text ≠ mechanismus (OpenCode tvrdí vynucení, které v kódu neexistuje). | **STŘEDNÍ–VYSOKÁ.** Potvrzuje náš směr: žádný framework, žádný RAG; skills formát už máme správně (`.github/skills`); verify-on-stop je přímý vstup pro náš PR template („dolož čerstvý důkaz") a v9 (loop nesmí skončit bez verifikace) |
| 17 | https://cursor.com/blog/scaling-agents | Cursor: long-running multi-agent (planners/workers/judge), 1M+ LoC browser, Solid→React migrace | Plochá koordinace selhala (zámky, risk-averse agenti); hierarchie planner/worker/judge funguje; model-per-role; „nejlepší systém je často jednodušší, než čekáte"; „harness a modely záleží, ale **prompty záleží víc**" (u koordinace). | **NÍZKÁ.** Multi-agent škálování je mimo náš cíl (2 lidé); jediné přenositelné poučení: odstraňovat složitost (koresponduje s naším smallest-change), a že prompt tuning u koordinace neznamená opuštění deterministických checků u korektnosti |
| 18 | https://www.anthropic.com/research/multi-agent-research-system | Primární zdroj „90 %" (Anthropic, 06/2025) | 90,2 % na **výzkumném** evalu; token usage vysvětluje 80 % variance; multi-agent ~15× tokeny vs chat; „většina coding úloh má málo skutečně paralelizovatelných částí"; evals začít malým vzorkem (~20 query); deterministické safeguards (retry, checkpoints) vedle AI adaptability. | **NÍZKÁ/kontextová.** Podporuje single-agent přístup pro kód a náš malý vzorek metrik (10 nálezů/měsíc ≈ „start small evals") |
| 19 | https://kiro.dev/blog/harness-properties-in-lean/ | Kiro: Lean důkazy vlastností vlastního harnessu | Formální metody v produkčním agent systému (context management). | **NÍZKÁ.** Formální metody zůstávají mimo náš scope (rozhodnuto) — dokládá, že se používají, ale za ceny mimo náš rozpočet |
| 20 | https://openai.com/business/guides-and-resources/a-practical-guide-to-building-ai-agents/ | OpenAI: praktický průvodce agenty (use cases, model selection, tool design, guardrails, multi-agent) | Generický přehled bez nových principů oproti výše uvedenému. | **NÍZKÁ.** Kontext, nic nového |

### Co sken mění na našem návrhu (k potvrzení uživatele)

1. **v0**: metriky rozšířit o **changeset size drift** (medián velikosti diffu per repo) — levně měřitelný z `gh`; finding acceptance rate přijde až s AI review (v9+).
2. **v9**: opravná smyčka musí být **bounded** (cap pokusů/PR, token budget, wall-clock) a **suppression/noqa/přeskočené testy v agent commitu se počítají jako eskalace rizika**, ne jako průchod (AWS Control 2).
3. **v10**: **risk-tiered autonomie** (docs/tooling vs. obchodní logika vs. pipeline config) a náběh AI review ve dvou krocích — nejdřív advisory panel s měřením acceptance/recall, blokující policy gate až po prokázané spolehlivosti (AWS Fig. 4). Auto-merge zůstává nejvzdálenější horizont.
4. **Potvrzeno skenem:** žádný agentic framework, žádný RAG; skills formát `SKILL.md` v `.github/skills` je správná volba; „policy migruje z prózy do konfigurace" = náš Prose→Code směr je mainstream, ne experiment.
