# Fit Cult

Fit Cult is a native SwiftUI app for iPhone running iOS 26 or later. It stores profiles, measurements, workouts, plans, and coach conversations on the device.

## Run the iPhone app

1. Open `FitCult.xcodeproj` in Xcode 26 or later.
2. Select the **FitCult** scheme and an iOS 26 or newer iPhone simulator, then press **Run**.
3. To test Apple Health, select a connected iPhone and choose a development team that can provision the HealthKit capability in **Signing & Capabilities**. If needed, use a bundle identifier registered to that team. Keep the previous bundle identifier and signing identity when updating an installed copy so iOS keeps its data.

The floating bottom bar uses SwiftUI’s native `glassEffect` with a capsule shape. There is no app navigation bar at the top. The iPhone system status bar remains visible. The floating bar hides while the keyboard is open and returns to the bottom when the keyboard closes.

**Log** opens on today. Use the calendar or arrows to enter or edit earlier workouts. Strength entries can include sets, reps, and a load in kilograms or pounds. Time is optional when strength counts are recorded. Enter load per rep consistently for each exercise. The review shows logged totals, primary and supporting muscle groups on a front/back map, and which trained areas could feel sore. It cannot predict pain or diagnose an injury. For unfamiliar movements, tag the muscle groups manually or confirm a suggestion from on-device AI when available. Lifting volume combines both load units in kilograms. Earlier loads continue to be treated as kilograms.

**Workouts** has Exercises, Home, and Equipment views. Home lists bodyweight exercises that require no equipment and includes three ready-to-log routines. Search by name, muscle group, equipment, or a common alias such as “cable crossover” or “chest press machine.” In Live Workout, tap the current library exercise to search and choose another. Equipment guides explain what each item is used for, which muscles it can train, and how to set it up. Open a related exercise to see its form cues or log it.

**Coach** supports Gemini for general questions and uses Apple's on-device Foundation Models or built-in guidance for personal questions and workout reviews. **Planner** creates a 7-day or 28-day program with completion tracking and optional meal ideas. **Profile** charts measurements and lets you update your training preferences. Body-fat percentage is optional and self-reported.

The [Cleveland Clinic guide to delayed-onset muscle soreness](https://my.clevelandclinic.org/health/symptoms/delayed-onset-muscle-soreness) informs the soreness guidance. Coach's fat-loss guidance follows the [CDC healthy-weight overview](https://www.cdc.gov/healthy-weight-growth/losing-weight/index.html) and a [review of exercise-induced spot reduction](https://doi.org/10.5114/hm.2022.110373).

## Training days

Open **Workouts → Days** and pick a dedicated muscle day such as Chest, Back, Shoulders, Legs, or Arms, or choose a split such as Push, Pull, Upper Body, or Full Body. Choose Gym or No equipment. Leg Day has one exercise slot each for quads, hamstrings, glutes, calves, and inner thighs. Use **Swap** where alternatives are available. **Start live workout** queues the selected exercises with set and rep targets. **Open in Log** lets you edit the exercises you completed before saving.

## Suggested sets

Open **Suggested sets** in Log or Live Workout and choose a body part. Turn on **No equipment** for home exercises. In Log, load one exercise or a full group and edit the suggested numbers before saving. In Live Workout, choose an exercise or use the group in order. The starting targets stay visible while you count actual reps. **Save & next exercise** records the current exercise and resets the timer for the next one.

## Live workouts and daily schedule

Tap **Live workout** in Log, or start from an exercise guide in Workouts. Choose an exercise, start the timer, tap **+** to count each rep, and use **Complete set** to start the optional rest countdown. Pause or resume at any time. Saving retains different rep counts across sets and records the elapsed time.

The daily exercise grid is in Log. Drag an exercise tile onto either day arrow, or use **Copy to next day** from its menu. The copy appears as a planned exercise. Open it on its scheduled day or later to record the actual workout. Planned exercises do not count toward activity or get shared with Apple Health.

Activity switches between a seven-day view and a monthly heatmap. Swipe the category cards to see each category’s share of the period. Tap a day in the weekly chart or monthly heatmap to open its log.

Open **Log → Workout review** for the selected day, its calendar week, or its calendar month. The muscle map and breakdown show which areas were trained and how many logged entries used them as primary or supporting muscles. The active calorie range covers completed workouts with a duration and uses typical intensities for adults aged 19–59 from the [Adult Compendium of Physical Activities](https://pacompendium.com/). It uses the most recent weight recorded by each workout date when available. Workout logs do not measure fat or calories burned in individual body areas.

## Gemini and monthly activity

In **Coach → Connect Gemini**, paste an API key from a free-tier project in [Google AI Studio](https://aistudio.google.com/apikey). Tap **Test and connect** to send a short fixed test request to Gemini 3.5 Flash-Lite. Fit Cult saves the key in the iPhone Keychain once the test succeeds. To check an existing key, use **Test saved connection**. The coach uses the same model for general questions. Fit Cult sends just the submitted general question and its generic coaching instructions. Your profile, saved workouts, Apple Health data, and prior chat messages stay on your device. Keep private information out of general questions, because Google may use free-tier input to improve its products. See [Gemini API pricing](https://aistudio.google.com/docs/pricing) and [Google AI Studio terms](https://aistudio.google.com/docs/terms). The on-device coach is available when Gemini is disconnected or cannot reply.

**Log → Monthly activity** shows workout frequency in violet. Brighter tiles represent more exercises logged on a day. Tap a date to open its log or use the arrows to browse earlier months. **Belly** marks the front abdominals on the body map and uses the Core category when planning.

## Exercise suggestions and workout routines

Type the first letter or a word such as “bench” in **Exercise name**. Suggestions come from the exercise list, your saved routines, and your log. Tap a suggestion to fill the name and category, or keep typing a custom exercise.

In **Log → Workout routines**, build a named routine or save the current day's exercises as a routine. Add as many exercise rows as you need, with optional defaults for sets, reps, load, and duration. For sets performed at different weights, add separate rows for the same exercise. When logging a routine, choose the date, adjust what you actually did, and skip any exercises as needed. Logging creates regular workout entries and keeps the saved routine available to reuse.

## Smart-scale readings

Pair the scale in Healthify and take a weigh-in. In Apple Health, check **Data Sources & Access** under Weight or Body Fat Percentage to see whether Healthify shared a reading. In Fit Cult, open **Profile → Smart scale → Connect a scale** and allow Apple Health read access. Select Healthify by name if it appears as a source. Refresh after taking another measurement.

Fit Cult can display weight, body fat percentage, lean body mass, and BMI shared by the selected Apple Health source. The view shows recent readings from the past year, keeps the source and sample dates visible, and does not change your manual profile measurements. Direct Bluetooth pairing and scale-specific muscle or protein percentages are not part of the Apple Health connection.

## Local profiles and Apple Health

On a fresh install, Fit Cult opens its profile setup directly. An existing installation opens its existing local profile, including the active profile from the earlier sign-in version. Fitness data stays on the device.

1. Open **Profile → Apple Health & Fitness → Connect Apple Health**. Choose whether Fit Cult can read Steps and Workouts and save Workouts. You can change permissions in **Health → profile → Apps and Services → Fit Cult**. HealthKit may return no records if read permission is unavailable, so Fit Cult reports the data it receives.
2. In **Log**, select a date to see its step total and workouts from Apple Watch or other sources that recorded data in Apple Health. This section shows Health records separately from the manually logged exercises used for the workout review. **Pause Health sync** stops Fit Cult reading and sharing, and Apple Health controls the system permissions.
3. To send an entry to Apple Health and the Fitness workout history, open a saved log entry and tap **Share saved workout with Apple Health**. Confirm the activity type, actual finish time, and duration. A workout can be shared once it has a valid time and duration. Later changes can be shared again using the same workout identity. Deleting the local entry leaves its workout in Apple Health, where you can manage it directly.

Fit Cult writes activity type, start time, end time, and duration. It keeps sets, reps, load, notes and body data in Fit Cult. No calorie estimate is written. Apple Fitness controls how saved workouts contribute to activity rings. See [HealthKit permissions](https://developer.apple.com/documentation/healthkit/authorizing-access-to-health-data) and [Apple’s workout documentation](https://developer.apple.com/documentation/healthkit/hkworkout).

## Use the WebGL2 effect on a website

Copy `Web/liquid-glass.js` next to your HTML. It is a standalone script with no dependencies. Give the parent area a size, mark glass elements with `data-glass`, and set a CSS border radius on each. The canvas supplies the source pixels, so use the animated default or pass an image URL for the background you want to refract. Use a same-origin image or a server that allows cross-origin image requests.

```html
<style>
  .glass-area {
    min-height: 270px;
    display: grid;
    align-items: end;
    justify-items: center;
    padding: 24px;
    overflow: hidden;
    color: white;
    background: #221b3f;
  }

  .glass-nav {
    display: flex;
    flex-wrap: wrap;
    justify-content: center;
    max-width: 100%;
    gap: 18px;
    padding: 16px 24px;
    border-radius: 999px;
    box-sizing: border-box;
  }

  .glass-nav a { color: inherit; }
</style>

<section id="glass-area" class="glass-area">
  <nav class="glass-nav" aria-label="Fitness" data-glass>
    <a href="#today">Today</a>
    <a href="#workouts">Workouts</a>
    <a href="#coach">Coach</a>
    <a href="#planner">Planner</a>
  </nav>
</section>

<script src="./liquid-glass.js"></script>
<script>
  const glass = window.createLiquidGlass(document.querySelector('#glass-area'));

  // Optional overrides. Omit image to use the animated colour background.
  // glass.set({ image: './training.jpg', bend: 1.6 });

  // Remeasure after a layout change the observers cannot see.
  // glass.refresh();

  // When removing or replacing the entire area:
  // glass.destroy();
</script>
```

The default options are `rimWidth: 38`, `bend: 1.4`, `dispersion: 0.22`, `zoom: 1.06`, and `highlight: 0.9`. Pass these to the constructor or update them with `set()`. Set `image: null` to return to the generated background. The renderer follows up to 12 visible glass elements. For an image background, it redraws when geometry, lighting, or options change. When moving shapes using an external animation loop, call `refresh()` after the move. For WebGL2 fallback, set a CSS background on the area as in the example.

## React and Next.js

Load the script once on the client and use the same CSS from the HTML example. For React + Vite, place the file in `public/liquid-glass.js` and add `<script src="/liquid-glass.js"></script>` before the application entry script in `index.html`. For Next.js App Router, place the file at the same path under `public/` and add `<Script src="/liquid-glass.js" strategy="beforeInteractive" />` from `next/script` in the root layout.

```jsx
'use client';
import { useEffect, useRef } from 'react';

export default function GlassNav() {
  const area = useRef(null);

  useEffect(() => {
    const glass = window.createLiquidGlass(area.current);
    return () => glass.destroy();
  }, []);

  return (
    <section ref={area} className="glass-area">
      <nav className="glass-nav" aria-label="Fitness" data-glass>
        <a href="#today">Today</a>
        <a href="#workouts">Workouts</a>
        <a href="#coach">Coach</a>
        <a href="#planner">Planner</a>
      </nav>
    </section>
  );
}
```

For Vue 3, call `window.createLiquidGlass(area.value)` in `onMounted` and call `glass?.destroy()` in `onBeforeUnmount`. Load the script before the Vue entry point and attach `ref="area"` to the parent section.
