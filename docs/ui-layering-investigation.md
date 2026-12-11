# Native UI layering and CAI synchronization

On 2026-12-11 the user confirmed that everything works and closed all outstanding game tests. Earlier requests for checks below are historical.

Follow-up, 2026-10-07: the user chose an explicit-priority experiment before a
larger resolver. Native screens without popup priority now use 99, native popup
roots use explicit priorities, and frontend setup pickers are owned child views.
Diplomacy and CAI-only views are excluded. See `non-popup-ui-priorities.md` for
the current policy; the investigation/design below describes the original state
and a possible future approach, not an authorized next implementation stage.

Investigation completed 2026-10-06 using checked-in vanilla/DLC Lua, XML,
Forge documentation and IDE stubs. This is a design investigation, not a runtime
fix. The configured Steam installation path was unavailable in this environment;
no engine execution or reproduction of the reported occurrence was performed.

## Findings

Civ VI uses several mechanisms together:

1. **Normal control hierarchy.** Declaration/sibling order determines ordinary
   rendering and mouse/touch precedence. Parent placement matters, and native
   reparenting can change it. A panel does not rise simply because it opened later.
2. **Popup queue.** QueuePopup applies priority and parameters. Some queued
   screens deliberately retain their parent placement for rendering and input.
   Delayed popups can enter the queue before they become visible.
3. **Modal stack.** PushModal/PopModal provide another native ownership mechanism.
   Control modality and ModalBlocksInput also affect input.
4. **Input contexts and handlers.** Reveal/Shell/World action contexts and native
   Lua handlers affect keyboard handling. Visual order alone is not a complete
   description of keyboard ownership, especially with tutorials and multiplayer.

Representative cases:

- ResearchChooser and EspionageChooser are ordinary animated TopLevelHUD
  children; ProductionPanel is a PartialScreens child. Their base open paths do
  not QueuePopup. TechTree also opens by unhiding its normal Screens context.
- GovernmentScreen queues at Low but explicitly retains normal rendering and
  input placement, and stays visible in the queue. ReligionScreen and multiple
  expansion screens use the same pattern.
- EspionagePopup queues at Low. TechCivicCompletedPopup queues at Low with
  DelayShow. ReportScreen queues at Medium without the parent-placement flags.
- InGamePopup uses PushModal. Frontend kick and hotseat-edit confirmations also
  use the modal stack.

Screen names and CAI widget types cannot determine native placement. A screen
called Popup can retain hierarchy placement; a normal screen can use QueuePopup.

## Why CAI diverges

CAI maintains an independent total order using priority, stickyTop and push
serial. A Low chooser pushed after a Low popup wins in CAI regardless of native
placement. Deferred population and animation callbacks make this timing-sensitive.
The EspionageChooser below-popup workaround is evidence of this existing mismatch,
but does not generalize to other screen pairs.

Popup wrappers can compound the mismatch. EspionagePopup and
TechCivicCompletedPopup only call the manager when their own CAI dialog is top;
otherwise they call the original handler. Native input can therefore act on the
popup while CAI focus describes a different screen. HandleInput itself uses
CurrentPath, not a native context owner. Push with ignoreFocus can also leave
CurrentPath and GetTop disagreeing temporarily.

Native queued contexts may be hidden temporarily and later shown again; CAI can
retain their roots. Keeping that state is useful, but being registered must be
distinct from currently eligible to receive input. Native context visibility is
not automatically linked to CAI widget IsHidden.

## Recommended design

Associate every native screen root with its owning ContextPtr. Keep registered
roots and their return focus alive independently of which root is eligible now.
Replace push-time approximation with a central resolver of current native
placement and input ownership. Proposed resolution process:

1. Snapshot native popup/modal state and the relevant live context hierarchy.
   Establish engine array direction, identity and flags first; do not guess them.
2. Resolve modal and popup placement using actual native state and parameters.
   RenderAtCurrentParent and InputAtCurrentParent must be considered separately.
   Queue membership alone must not promote a screen above normal hierarchy.
3. Resolve normal contexts by their current ancestor/sibling positions and live
   visibility. Account for temporary popup hiding, bulk hide and closing animation
   state. Do not hard-code a universal category order from one expansion XML.
4. Place CAI-only dialogs, lists and search views relative to their owner root.
   They inherit that owner's native placement and cannot outrank an unrelated
   native popup merely by receiving a later push serial or inherited priority.
5. Reconcile selected root and CurrentPath together before dispatch and speech,
   restoring cached focus only when ownership changes. Recheck ownership after
   synchronous activation changes it; retain down/up key ownership safeguards.
6. Use a common screen input bridge so the native context that receives an event
   can route it to the matching CAI owner. Define native fallback for unhandled
   input centrally and preserve CAI-inactive behavior. Merely consuming every
   event or dropping original callbacks would change vanilla behavior.

The engine may legitimately offer input to several contexts. The resolver should
model those exceptions explicitly while CAI chooses one accessible focus owner.
An unrepresented blocking native modal/popup must not silently grant background
CAI interaction; its owner needs an adapter or an explicit diagnostic.

Reconciliation should run at relevant lifecycle changes and immediately before
input, using cached context references and cheap live checks. Avoid scanning every
control on every key or rebuilding widgets just to refresh order. The existing
popup-change callback belongs to InGame's delayed-popup release logic; chain it
if used, and keep ordinary panel/modal lifecycle hooks too.

## Evidence and runtime questions

The native TunerUtilities already reads GetPopupStack entries as ID/Priority/Flags
and traverses GetRootContexts/GetChildren. GetModalContexts exists, but the vanilla
utility leaves its interpretation unfinished. The following need engine capture:

- Which end of popup/modal arrays is top, including equal-priority insertion?
- What object/path uniquely identifies a queued context? ID alone may collide.
- How do Flags expose parent placement, delayed showing and always-input behavior?
  Does GetPopupParameters expose those queue options as well as caller parameters?
- How are Current and Default priorities resolved in the native queue?
- What are the relative render/input rules for explicit modals and queued popups?
- Does IsVisible include hidden ancestors and popup suppression in these contexts?
- How do tutorials' always-input controls and multiplayer pause exceptions affect
  input traversal? Which root/context receives each key before it is consumed?

A focused debug capture should record native popup/modal state, owning context
paths/visibility, CAI stack/CurrentPath and the handler receiving each event during
popup-plus-late-chooser, chooser-plus-popup, modal-over-popup and close/restore
sequences. This is the proposed next implementation stage. It should establish
the unknown API contracts before building the resolver or migrating all screens.

Source anchors:

- [Base hierarchy](../decompiled/Assets/UI/InGame.xml) and
  [XP2 hierarchy](../decompiled/DLC/Expansion2/UI/Replacements/InGame.xml).
- [Government placement parameters](../decompiled/Assets/UI/Screens/GovernmentScreen.lua),
  [panel animation](../decompiled/Assets/UI/AnimSidePanelSupport.lua),
  [native introspection](../decompiled/Assets/UI/Utilities/TunerUtilities.lua).
- [Native popup lock/input context](../decompiled/Assets/UI/PopupManager.lua),
  [Forge control and input reference](Civ-6-Documentation/Civ6Docs.html).
- [CAI stack and dispatch](../src/UI/uiManager/CAIUIScreenManager.lua),
  [popup wrapper](../src/UI/inGame/EspionagePopup_CAI.lua),
  [chooser workaround](../src/UI/inGame/EspionageChooser_CAI.lua).


## Native UI layering investigation (2026-10-06)

- User clarification (2026-10-07): priority 99 is for standalone native screens. Owned pickers, dialogs and CAI modal views retain inheritance or child ownership when required to sit above their opener. ChooseArtifact, DisloyalCityChooser, EspionageEscape and TreatWithTribePopup use inherited priority; automated production-adapter tests verify opening above owners at 99 and Current, then restoring the owner on close. Notification Center closes before invoking native notification activation, but these dialogs must also remain usable when opened from a higher-priority owner. This ownership exception supplements the native-reparenting exception; it does not change CAI-only views.
- Implemented priority experiment (2026-10-07): native screen roots without a native popup priority explicitly push at 99, with diplomacy and CAI-only views excluded. Native popup roots previously inheriting now use their native queue priority: GovernorPanel/GovernorAssignmentChooser/ClimateScreen/UnitPromotionPopup/SecretSocietyPopup Low, CreateCorporationPopup High, MapPinPopup Current, and frontend MainMenu Low. GovernorPanel's native Open also reparents to `/InGame/Screens`; Quick Deals keeps inheritance under the user's explicit native-reparenting exception. Frontend setup's four native pickers open with SetHide(false) while the queued setup parent remains mounted at Current; they now attach as input-trapping CAI children with CaptureReturnFocus/RestoreReturnFocus instead of independent stack roots. CityStatePicker preserves its child on temporary hiding, as the other three already distinguish intentional closure. The manager comparator, diplomacy, and CAI-only push calls are unchanged. Current inventory: `docs/non-popup-ui-priorities.md`; game checks: `docs/refactor-game-tests.md`.
- Priority inventory: `docs/non-popup-ui-priorities.md` lists ordinary native screen roots and CAI-only stack views. GovernorAssignmentChooser currently uses CAI Current despite native Low with parent-placement flags. GovernorPanel/ClimateScreen/Quick Deals omit CAI priority and therefore inherit; TechTree/CivicsTree also inherit through CAIResearchTree. Quick Deals explicitly queues with both parent-placement flags and reparents to `/InGame/Screens`. The directly shown ChooseArtifact, DisloyalCityChooser, EspionageEscape, DeclareWarPopup and TreatWithTribePopup have no QueuePopup/PushModal open path in their native implementations; CreateCorporationPopup does queue through ExclusivePopupManager:Lock.
- Documentation follow-up: Forge's XML `TutorialActive` attribute explicitly places a control and its children above the tutorial overlay while keeping them responsive to input (`Civ6Docs.html`, lines 9612-9613). This is a native overlay-order/input exception to account for in synchronization. A targeted search of the checked-in documentation found no additional general UI draw-order specification and no PopupPriority/QueuePopup reference; `LoadOrder.md` concerns mod action loading, not runtime UI ordering.
- Civ VI does not have one universal screen-priority number. Ordinary contexts follow the live control hierarchy; popup queue placement and explicit modal placement are separate mechanisms. Base, XP1 and XP2 `InGame.xml` group contexts into Core, WorldViewControls, HUD, PartialScreens, Screens, TopLevelHUD, WorldPopups, FakePopups and Diplomacy, followed by additional upper contexts. The base XML explicitly says declaration order matters for rendering and mouse/touch priority. ProductionPanel is under PartialScreens; TechTree/GovernmentScreen under Screens; ResearchChooser/EspionageChooser under TopLevelHUD. Showing a later-created CAI root does not change those native relationships.
- `AnimSidePanelSupport.CreateScreenAnimation().Show()` unhides the owning context and plays its slide animation; it does not queue a popup or reparent. Hide invokes its close callback at the start of the outgoing animation, then actually hides the context at animation end. CAI registration/readiness and native visibility can therefore change at different moments.
- Queue membership alone does not imply elevated render/input placement: GovernmentScreen explicitly queues at Low with `RenderAtCurrentParent=true`, `InputAtCurrentParent=true`, and `AlwaysVisibleInQueue=true`, with a comment explaining that it should render in the hierarchy rather than above everything. ReligionScreen, GreatPeoplePopup, GovernorPanel, GovernorAssignmentChooser, ClimateScreen and HistoricMoments also use these flags. Treat render placement and input placement separately. FullscreenMapPopup additionally uses `AlwaysInputInQueue=true` to allow interaction during multiplayer pausing.
- Ordinary queued popups include EspionagePopup at Low and TechCivicCompletedPopup at Low with `DelayShow=true`. InGame owns `SetPopupChangeHandler(OnPopupQueueChange)` and releases delayed popups through `ShowDelayedPopups()` after a 0.1-second refresh countdown, provided bulk hide and popup-queue disabling permit it. Do not replace that callback without chaining existing behavior.
- Explicit modals use `UIManager:PushModal(context)` / `PopModal(context)`: see InGamePopup and frontend ConfirmKick/EditHotseatPlayer. Forge docs also expose control `SetModal`/`IsModal` and XML `ModalBlocksInput`. Modal ownership cannot be reconstructed from PopupPriority alone.
- Native inspection APIs exist: `UIManager:GetRootContexts()`, context/control `GetChildren()` / `GetParent()`, `UIManager:GetPopupStack()`, `UIManager:GetModalContexts()`, `UIManager:IsInPopupQueue(context)`, and `ContextPtr:GetPopupParameters()`. Vanilla TunerUtilities traverses roots/children in `ipairs` order, and reads popup entries' `ID`, `Priority`, `Flags`. It does NOT establish popup entry context identity, flag bit definitions, stack top direction, or modal entry structure. Its modal inspection has a comment that further investigation is needed. Verify these contracts in the running engine before implementing ordering against them.
- Forge docs describe `Reparent()` as moving a control to its parent's last child index; TechTree reparents tutorial pointers to put them on top. Runtime hierarchy is preferable to a fixed XML-derived ordering. XML `Layer` is a shader/render-pass mechanism explicitly documented as unsuitable for general UI Z-order.
- The IDE enum snapshot gives Low=100, Medium=500, High=1000, Tutorial=2000, Civilopedia=3000, Utmost=5000, Current=9999 and Default=10000. Native handling of Current/Default and equal-priority popup insertion is engine code, not established by these numeric values. CAI currently compares them literally; do not claim equivalence without a runtime comparison.
- CAI's `SortStack()` orders every root by priority, stickyTop and push serial; `GetTop()` returns the last entry. Push inherits the old top's priority when none is supplied. Neither ordering nor root eligibility automatically consults native context placement, popup/modal ownership or native visibility. `UIWidget:IsHidden()` checks its supplied predicate and CAI ancestors, not an automatically associated ContextPtr. `ignoreFocus` skips focus updating after changing the stack and can leave CurrentPath rooted somewhere other than GetTop until a later reconciliation.
- Concrete mismatch path: ResearchChooser and ProductionPanel push at Low, as do EspionagePopup and TechCivicCompletedPopup. A later asynchronous panel push can become CAI top without changing native popup placement. The latter popup wrappers dispatch CAI only when their own dialog is CAI top; otherwise they fall through to the original native handler. EspionagePopup's original handler closes on Escape key-up. This establishes a code path for native popup input while CAI focuses another root; the user's exact occurrence was not reproduced in-game during this investigation. EspionageChooser's existing `below=CAI.EspionagePopupDialogId` workaround covers only that named pair.
- `ContextPtr:SetInputHandler(fn, true)` selects the InputStruct callback signature; true is NOT an always-receive-input flag. Forge docs say consumption stops further handlers within the engine root context, but does not suppress input in other engine roots. InputSupport contexts also matter: ExclusivePopupManager pushes Reveal while locking and pops it when unlocking; input-context changes must remain coordinated with vanilla lifecycle.
- Proposed synchronization and unresolved runtime checks are detailed in `docs/ui-layering-investigation.md`. No runtime behavior changed in this investigation.

## UIScreenManager priority stack

- `UIWidgetPriority` defines shared root-widget priority levels:
  - `Low = -10`
  - `Normal = 0`
  - `High = 10`
- `mgr:Push(widget, priority)` accepts a numeric priority. Nil priority resolves to `Normal`.
- Stack sorting is deterministic: priority wins first, then push order breaks ties. Equal-priority widgets therefore behave like a normal last-in-first-out stack.
- The active root is always `mgr:GetTop()`, which is the last entry after sorting.
- Pushing a lower-priority root does not refocus or reannounce the existing active root when it remains on top.
- `mgr:Pop()` removes the active root. `mgr:Pop(widget)` removes a specific root widget if a screen needs to close a non-active lower-priority root.
- `mgr:SetFocus(...)` and `mgr:SetFocusPath(...)` only apply focus when the target path belongs to the active root, preventing lower-priority screens from stealing focus while a higher-priority modal/popup is active.

## View lifecycle audit (2026-10-05)

- Manager RemoveFromStack destroys the removed root and restores focus; callers must not add a second destruction or restoration. It also rejects stale manager references after cross-context shutdown. Thin screen close functions additionally clear their own references, and that mutation remains screen-owned.
- EventPopup vanilla OnClose calls ShowNextQueuedPopup synchronously. CAI removes the old dialog before the native callback can build the next one. Other screens retain separate hidden-context, top-dialog identity, tutorial Escape and native fallback checks; these are not equivalent to testing whether a root exists anywhere in the stack.
- View switches retain different identities and work: city-states restore player identity, governors restore governor identity, and WorldRankings rebuilds an active victory entry and restores competitor-team identity. Their one-line toggle functions do not justify another lifecycle owner.
- Matching sort-dropdown refreshes use the first option matching column and direction, ignore direction for a nil natural-order column, and set the index silently. No match leaves selection unchanged; absent not-yet-built dropdowns are expected. CAIColumns.SyncSortSelection owns this contract. Better Reports unit sync also replaces options and falls back to the first item; report city status uses a string natural sentinel; these distinct adapters remain local.

## October experiment before sign-off

- Original layering investigation: `docs/ui-layering-investigation.md` and `docs/ui-layering-investigation.md` document hierarchy, popup flags, modal/input contexts and remaining engine API questions. A larger resolver/diagnostic project is deferred in favor of the user's priority experiment.
- User-directed priority experiment implemented (2026-10-07): native roots without native popup priority now use 99; diplomacy and CAI-only views are excluded. Governor Panel/Assignment/Climate use their native Low (100); formerly inherited promotion/secret-society/corporation/map-pin roots and MainMenu now use explicit native priorities. Quick Deals keeps inheritance because its native context reparents. Frontend setup pickers are owned children with trapped input and return focus, per the user's frontend clarification. Inventory: `docs/non-popup-ui-priorities.md`; focused game checks: `docs/refactor-game-tests.md`. The user subsequently confirmed the experiment.
- Ownership clarification (2026-10-07): priority 99 applies to standalone native screens; owned dialogs/pickers/modal views must stay above their opener through inherited priority or child ownership. Artifact/disloyal-city/spy-escape/clan dialogs now inherit; frontend setup pickers are owned children. CAI-only views are unchanged. Full verification passes 120,074 assertions, including 120 layering checks; all changed Lua compiles and six frontend replacements preserve native code outside accessibility blocks. The [game checks](refactor-game-tests.md) subsequently passed.
