# VELTRIX UI/UX design: agent log

This is the raw record of the agent conversations for the UI/UX design task. The curated design is in [2026-12-12-veltrix-ui-ux-design.md](../superpowers/specs/2026-12-12-veltrix-ui-ux-design.md).

## Session 1 — 2026-12-12 — Builder check of the design document

**You (dispatching `general-purpose`):**

> You are a talented Flutter engineer and automotive UI designer. You've been handed a design document and asked to put together a plan to build what it describes. You will not be able to talk to the person who wrote it.
>
> Read /Users/iroshanaranasinghe/StudioProjects/My Projects/VELTRIX/docs/superpowers/specs/2026-12-12-veltrix-ui-ux-design.md (you may also look at the Flutter project in that repo for context).
>
> Report only the questions you'd still need answered before you could plan this well: places where you'd have to guess and a wrong guess would matter. For each, give the question and why the answer changes the plan. Rank them by importance.
>
> Skip anything the document explicitly leaves to the builder, and anything you could reasonably decide yourself. Skip nitpicks about wording.
>
> If nothing important is left, say "nothing important left".

**`general-purpose`:**

> I read the spec, the direction doc, the brainstorm mockups in `.superpowers/brainstorm/` and the current `lib/` code. These are the questions that would still change the plan, most important first.
>
> 1. **What car artwork goes in a shippable build?**
>    - Section 11 says the four supplied photos may be used for development but not shipped until their rights are cleared. Every car screen depends on bundled photo + paint-mask pairs: the Home hero, Garage, medallions, Driving mode and Screen saver.
>    - The answer decides whether the plan needs:
>      - a source-agnostic catalogue loader plus placeholder art (and what kind: the drawn line-art silhouettes that were rejected, the user-photo-only path, or no car at all);
>      - a task to get licensed or commissioned images;
>      - or only a dev-only build.
>    - It also says whether "done" means releasable at all.
>
> 2. **Who produces the cleaned paint masks and the verified paint lists, and from what?**
>    - Section 6.3 makes manual mask cleanup part of adding each car. Section 6.1 says the paint names and colours in the mockups are samples that must be checked for each model.
>    - If the builder does this, the plan needs image-editing work and research per car. If the owner supplies them, the plan needs a hand-off format and the Garage is blocked on them.
>    - The answer depends partly on question 1: new images need new masks.
>
> 3. **What screen size in dp does the owner's head unit actually report?**
>    - The spec gives the wide layout as "1920×720" and short landscape as "1280×480", but sets heights and widths in dp ("under 480 dp", 400 dp column, 90 dp medallions).
>    - A 10" 1920×720 panel at a device pixel ratio of 1.5 is 1280×480 dp. It would then fall into the short-landscape layout (chip strip, 84 px speed, 300 dp media panel), not the main wide layout the mockups show.
>    - This decides which layout is the primary target to build and test first. It also decides whether the existing `Breakpoints` thresholds are right.
>
> 4. **Where do the Home/Work ETAs, "Where to?" results and recent destinations come from?**
>    - Live ETAs and place search need a routing/geocoding service. That clashes with "everything works locally" and "no server-side features", and may need an API key or paid account (Google, Mapbox, OSRM and so on).
>    - Possible answers:
>      - **Full in-app search:** a geocoding provider, key handling and offline states.
>      - **Text hand-off:** the query just goes to Maps or Waze.
>      - **No ETAs:** the ETA display is dropped.
>    - Each of these makes a very different navigation module.
>    - Related gap: nothing says where Home and Work addresses are set. They are not in the Settings groups.
>
> 5. **Does phone GPS speed count as the "reliable speed source" that triggers moving locks and auto Driving mode?**
>    - Today GPS is the only real source (OBD-II stays "not set up").
>    - **If yes:** the locks are live from day one. The plan then needs hysteresis and handling for GPS dropouts, for example in tunnels, so the UI doesn't flicker between locked and unlocked.
>    - **If no:** sections 5.2, 5.8 and 8 never trigger yet, and those locks can be built as dormant plumbing.
>
> 6. **What is the head unit's day/night signal, and is supporting it a requirement?**
>    - Auto day/night prefers "the head unit's day/night signal when detected". On aftermarket Android units that is a vendor-specific broadcast, system property or illumination wire. It depends on the firmware (for example FYT or TS10 builds), not Android.
>    - Knowing the unit's platform decides whether the plan includes native Kotlin research and integration for that vendor, or treats it as best-effort with sunrise/sunset only.
>
> 7. **What does the single Garage/Status rail item open, and what are the five portrait bottom-bar items?**
>    - The spec and the `home-v2` mockup have one rail slot for two separate routes: `/vehicle` (Garage) and `/connectivity` (Status). The portrait bar is "five items" with no list, so where Settings sits on phones is unclear.
>    - Related: the existing `FeatureDestination`s `customization` and `voiceAssistant` aren't mentioned. Should they be removed, kept as placeholders, or folded into Settings?
>    - This sets the router and shell structure that every screen hangs off, so it has to be fixed before parallel screen work.
>
> 8. **Which screens are in scope for this plan, and is there a required order or first release?**
>    - The spec covers about nine screens, a catalogue and recolouring pipeline, a settings restructure, a data migration and new native platform work. Its status is "Draft for approval".
>    - Knowing whether the plan should cover everything, or a first slice (for example Home + Garage + Settings) with the rest deferred, changes how the work is split into phases.

_Agent ID: a335678c72517bbd1_
