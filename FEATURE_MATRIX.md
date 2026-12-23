# FEATURE MATRIX: Telegram Android replication (Flutter)

Evidence: [DrKLO/Telegram](https://github.com/DrKLO/Telegram) `master`, read 2026-12-23. Paths are under `TMessagesProj/src/main/java/org/telegram/ui/` (`.java` omitted); `str X` is a key in `res/values/strings.xml`. Evidence shows that a feature exists; interaction details are a summary and need checking against the source during implementation.

Class: **Full** = works entirely on device. **Local simulation** = server behaviour faked with local data. **Backend-dependent** = needs real infrastructure or third parties; build UI only, clearly marked, until integrated. Priority: P0 core, P1 expected, P2 long tail.

## Totals

The statuses below describe the first build and have not been re-scored since the simulator features were added.

Status was judged by reading the code (2026-12-23); nothing was checked on a device or against the Telegram source. **Done** = the listed interactions work locally. **Partial** = some are missing or have no effect. **Simulated** = the listed flow is present but faked. **Not started** = nothing usable. Many Partial rows are also local simulations (see Class).

| Priority | Done | Partial | Simulated | Not started | Total |
|---|---|---|---|---|---|
| P0 | 6 | 42 | 1 | 3 | 52 |
| P1 | 1 | 28 | 2 | 22 | 53 |
| P2 | 0 | 8 | 0 | 61 | 69 |
| All | 7 | 78 | 3 | 86 | 174 |

## Onboarding, authentication, app lock
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| ONB-01 | Intro carousel | swipe pages, animated art, language switch, Start Messaging | IntroActivity; str StartMessaging | Full | P0 | Partial |
| ONB-02 | Phone entry | country code, formatting, confirm-number dialog, sync-contacts toggle, invalid/flood errors | LoginActivity | Local simulation | P0 | Partial |
| ONB-03 | Country picker | search, A-Z sections, no results | CountrySelectActivity | Full | P0 | Done |
| ONB-04 | Code entry (in-app, SMS, call, email) | digit boxes, resend countdown, auto-submit, shake on wrong code | LoginActivity; Components/AnimatedPhoneNumberEditText | Local simulation | P0 | Partial |
| ONB-05 | Real SMS / call / email code delivery | send and verify via Telegram auth servers | LoginActivity | Backend-dependent | P2 | Not started |
| ONB-06 | Sign-up name and photo, terms of service | avatar picker, accept or decline terms | LoginActivity; Components/TermsOfServiceView | Local simulation | P0 | Partial |
| ONB-07 | 2-step password login and recovery | hint, forgot password, reset account wait | LoginActivity; TwoStepVerificationActivity | Local simulation | P1 | Not started |
| ONB-08 | Passkey login and management | system credential sheet, add, delete | PasskeysActivity | Backend-dependent | P2 | Not started |
| ONB-09 | QR device linking | camera scan, permission, confirm session | CameraScanActivity; SessionsActivity | Backend-dependent | P2 | Not started |
| ONB-10 | Passcode lock screen | PIN or password, biometrics, retry delay, auto-lock | Components/PasscodeView; PasscodeActivity | Full | P1 | Partial |
| ONB-11 | Add and switch account | long-press Settings tab, account list, unread badges | MainTabsActivity; str AddAccount, SwitchAccountHint | Local simulation | P1 | Not started |

## Main navigation and chat list
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| NAV-01 | Bottom tabs (Chats, Contacts, Settings, Profile; optional Calls and News) | tap, scroll-to-top on reselect, badges, long-press menus, hide Calls tab | MainTabsActivity; MainTabsLayout; Components/glass/GlassTabsView | Full | P0 | Partial |
| NAV-02 | Screen transitions and swipe-back | slide push, interactive edge swipe, predictive back | ActionBar/ActionBarLayout | Full | P0 | Partial |
| NAV-03 | Chat list rows | avatar, online dot, preview, ticks, time, mute, pin, mention and reaction badges, typing, draft | DialogsActivity; Cells/DialogCell | Full | P0 | Partial |
| NAV-04 | Chat list states | shimmer loading, empty list, connecting / updating title | Components/FlickerLoadingView; Cells/DialogsEmptyCell | Local simulation | P0 | Partial |
| NAV-05 | Row swipe action | swipe to archive, pin, mute, read or delete (configurable) | DialogsActivity; Components/SwipeGestureSettingsView | Full | P0 | Partial |
| NAV-06 | Multi-select and context actions | long-press: pin, mute, delete, read, archive, add to folder, clear, block; drag pinned | DialogsActivity; str DialogPin, FilterAddTo | Local simulation | P0 | Partial |
| NAV-07 | Peek chat preview | long-press avatar: preview with menu | DialogsActivity; Components/ItemOptions | Full | P1 | Not started |
| NAV-08 | Folder tabs | swipe between folders, counters, long-press edit / reorder / mute all / mark read | Components/FilterTabsView; str FilterEdit | Full | P0 | Partial |
| NAV-09 | Archive | pull down to reveal, hide, archived list, archive settings | DialogsActivity; ArchiveSettingsActivity | Local simulation | P1 | Partial |
| NAV-10 | Stories bar | collapse on scroll, rings, add story, long-press menu | Stories/DialogStoriesCell | Local simulation | P1 | Partial |
| NAV-11 | Top banners and suggestion hints | birthday, password, premium, clear storage, unconfirmed login; dismiss | Components/DialogsActivityTopPanelLayout; Cells/DialogsHintCell | Local simulation | P2 | Not started |
| NAV-12 | Floating compose button | hide on scroll, open new message or story camera | Components/FragmentFloatingButton | Full | P0 | Partial |
| NAV-13 | Mini audio player and call bar | play, pause, speed, close; tap to expand | Components/FragmentContextView | Full | P1 | Not started |
| NAV-14 | Undo snackbars and bulletins | countdown undo for delete or archive, swipe dismiss | Components/UndoView; Components/Bulletin | Full | P0 | Partial |
| NAV-15 | Proxy indicator and offline state | shield icon, connection status | DialogsActivity; Components/ProxyDrawable | Local simulation | P2 | Not started |
| NAV-16 | Tablet two-pane and chat bubbles | split layout, floating bubble activity | LaunchActivity; BubbleActivity | Full | P2 | Not started |

## Search and discovery
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| SRC-01 | Global search | recents, frequent contacts row, clear history, keyboard handling | Adapters/DialogsSearchAdapter; Components/SearchViewPager | Full | P0 | Done |
| SRC-02 | Search tabs (chats, channels, apps, media, downloads, links, files, music, voice) | swipe tabs, lazy paging, multi-select | SearchTabsAndFiltersLayout; FilteredSearchView | Local simulation | P1 | Not started |
| SRC-03 | Filter chips (date, peer, type) | add and remove chips | Adapters/FiltersView | Full | P2 | Not started |
| SRC-04 | Public channel, bot and username results | join from result, similar channels | Adapters/SearchAdapterHelper | Local simulation | P1 | Not started |
| SRC-05 | Downloads manager | in progress, completed, pause, delete | Components/SearchDownloadsContainer | Local simulation | P2 | Not started |
| SRC-06 | Hashtag search | this chat / my messages / public posts | Components/HashtagActivity | Local simulation | P2 | Not started |
| SRC-07 | No-results state | animated sticker and text | Components/StickerEmptyView; str NoResultFoundFor | Full | P0 | Partial |

## Chat: timeline
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| CHT-01 | Header | avatar, title, subtitle (online, typing, members), tap for profile, back-button history menu | ChatActivity; Components/ChatAvatarContainer; Components/BackButtonMenu | Full | P0 | Partial |
| CHT-02 | Header menu | search, mute options, call, video call, wallpaper, auto-delete, clear history, delete, shortcut, report | ChatActivity; Components/ChatNotificationsPopupWrapper | Local simulation | P0 | Partial |
| CHT-03 | Message bubbles and grouping | tails, sent / read ticks, time, edited, views, dynamic width, date separators | Cells/ChatMessageCell; ActionBar/MessageDrawable | Full | P0 | Done |
| CHT-04 | Text entities | bold, italic, mono, code, quote, spoiler reveal, links, mentions, commands, custom emoji | Cells/ChatMessageCell; Components/spoilers/SpoilerEffect | Full | P0 | Not started |
| CHT-05 | Photo, video, GIF and album messages | grouped mosaic, progress ring, autoplay, spoiler cover | Cells/ChatMessageCell; Components/RadialProgress2 | Full | P0 | Partial |
| CHT-06 | Voice and video-note playback | waveform seek, speed, unread dot, expanding round video | Components/SeekBarWaveform; ChatActivity | Full | P1 | Partial |
| CHT-07 | Voice transcription | button, loading, collapse | Components/TranscribeButton | Backend-dependent | P2 | Not started |
| CHT-08 | File, audio, contact, location, venue cards | download states, open, save | Cells/ChatMessageCell | Local simulation | P0 | Simulated |
| CHT-09 | Stickers, animated emoji, dice, emoji effects | tap to replay, full-screen effect, open set | Components/RLottieDrawable | Full | P1 | Not started |
| CHT-10 | Link previews and Instant View | preview card, reader with font settings, in-app browser | ArticleViewer; web/BotWebViewContainer | Local simulation | P2 | Not started |
| CHT-11 | Service messages and unread divider | pin, join, title and photo changes; jump from pinned | Cells/ChatActionCell; Cells/ChatUnreadCell | Full | P0 | Partial |
| CHT-12 | Scrolling | paging, sticky date, scroll-down button with unread count, mention and reaction jumpers, jump to date | ChatActivity; CalendarActivity; Components/chat/buttons/ChatActivityBlurredRoundPageDownButton | Full | P0 | Partial |
| CHT-13 | Empty, greeting and restricted states | greeting sticker, secret / group intro, unsupported message | Components/ChatGreetingsView; Components/ChatBigEmptyView | Full | P0 | Partial |
| CHT-14 | Loading and send error states | skeletons, pending clock, red failed icon with retry | Cells/ChatLoadingCell; Components/MsgClockDrawable; str CancelSending | Local simulation | P0 | Partial |
| CHT-15 | Pinned message bar and pinned list | cycle pins, unpin, hide, list screen | ChatActivity; Components/ChatActivityTopPanelLayout | Full | P1 | Partial |
| CHT-16 | Non-contact and report bar | add, block, report spam | Components/ChatActivityTopPanelLayout | Local simulation | P2 | Not started |
| CHT-17 | In-chat search | up / down, result counter, by member, by tag, list view | Components/chat/ChatActivitySearchContainer; Components/SearchTagsList | Full | P1 | Partial |
| CHT-18 | Wallpaper and chat theme | gradient animation, pattern, per-chat theme sheet | Components/ChatThemeBottomSheet; ChatBackgroundDrawable | Full | P1 | Partial |
| CHT-19 | Translate bar and sheet | translate message or chat, choose language | Components/TranslateAlert2; RestrictedLanguagesSelectActivity | Backend-dependent | P2 | Not started |
| CHT-20 | Sponsored messages | hide, about ads, report ad | str HideAd, ReportAd; SearchAdsInfoBottomSheet | Backend-dependent | P2 | Not started |

## Chat: actions and gestures
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| ACT-01 | Message context menu | blur scrim: reply, copy, forward, edit, pin, delete, save, share, link, report; varies by type | ChatActivity; Components/ChatScrimPopupContainerLayout | Full | P0 | Partial |
| ACT-02 | Reactions | quick bar, expand picker, double-tap default, animation, who reacted | Components/ReactionsContainerLayout; ReactionsDoubleTapManageActivity | Local simulation | P0 | Partial |
| ACT-03 | Swipe to reply | drag with haptic and arrow | ChatActivity | Full | P0 | Done |
| ACT-04 | Multi-select mode | tap / drag select, forward, copy, delete, counter | ChatActivity | Full | P0 | Partial |
| ACT-05 | Text selection | long-press handles, copy, quote, translate | Cells/TextSelectionHelper | Full | P1 | Not started |
| ACT-06 | Delete dialog | delete for everyone, ban / report options, disintegration effect | Components/DeleteMessagesBottomSheet; Components/ThanosEffect | Local simulation | P0 | Partial |
| ACT-07 | Forward, reply and link preview options | hide sender or caption, move or resize preview, quote part | Components/MessagePreviewView | Full | P1 | Not started |
| ACT-08 | Share and forward sheet | search, multi-recipient, comment, topics | Components/ShareAlert; DialogsActivity | Local simulation | P0 | Partial |
| ACT-09 | Quick-share overlay | long-press share button, drag to recipient | Components/quickforward/QuickShareSelectorOverlayLayout | Local simulation | P2 | Not started |
| ACT-10 | Read and reaction viewers | seen-by list, read time, privacy-gated state | Components/MessagePrivateSeenView | Local simulation | P2 | Not started |
| ACT-11 | Report flow | reason tree, comment, confirmation | ReportBottomSheet; Components/ReportAlert | Backend-dependent | P1 | Not started |
| ACT-12 | Link and phone / username long-press menus | open, copy, call, add contact, add to calendar | ChatActivity; str CopyNumber, RelativeDateMenuSetAReminder | Full | P2 | Not started |

## Composer and input
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| CMP-01 | Input bar | multiline growth, send / mic morph, drafts, enter to send | Components/ChatActivityEnterView | Full | P0 | Partial |
| CMP-02 | Emoji, sticker and GIF panel | tabs, search, skin tones, recents, long-press preview, keyboard swap | Components/EmojiView; ContentPreviewViewer | Full | P0 | Partial |
| CMP-03 | Voice recording | hold, slide to cancel, lock, pause, trim, preview, view once; mic permission | Components/ChatActivityEnterView; str PermissionNoAudioWithHint | Full | P0 | Partial |
| CMP-04 | Video note recording | round camera, flip, zoom, mic/camera permission | Components/ChatActivityEnterView; RoundVideoSettingsActivity | Full | P1 | Not started |
| CMP-05 | Reply, edit and quote headers | cancel, tap to jump | ChatActivity | Full | P0 | Partial |
| CMP-06 | Formatting menu and link dialog | bold, italic, quote, spoiler, add URL | Components/EditTextCaption | Full | P1 | Not started |
| CMP-07 | Autocomplete panel | mentions, hashtags, commands, inline bots, emoji suggestions | Components/MentionsContainerView; Components/SuggestEmojiView | Local simulation | P1 | Not started |
| CMP-08 | Send long-press menu | silent, schedule, send when online, effects preview | MessageSendPreview | Local simulation | P1 | Not started |
| CMP-09 | Scheduled messages | date-time picker, list, send now, reschedule, empty state | Components/AlertsCreator; str NoScheduledMessages | Local simulation | P1 | Not started |
| CMP-10 | Send-as selector, slow mode, blocked bar | identity popup, countdown, join / unmute / unblock button | Components/SenderSelectPopup; Components/chat/layouts/ChatActivityChannelButtonsLayout | Local simulation | P1 | Partial |
| CMP-11 | AI text editor | rewrite, proofread, translate draft | Components/AIEditorAlert | Backend-dependent | P2 | Not started |
| CMP-12 | Rich-text article editor | block editing, tables, LaTeX | iv/RichEditor | Local simulation | P2 | Not started |

## Attachments and media
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| MED-01 | Attachment sheet | drag to expand, tabs, live camera tile, multi-select order | Components/ChatAttachAlert; Components/ChatAttachAlertPhotoLayout | Full | P0 | Partial |
| MED-02 | Media permission states | photo / camera request, limited access, denied with Open Settings | Components/PermissionRequest; str PermissionStorageWithHint | Full | P0 | Not started |
| MED-03 | Albums and send options | album picker, group, as file, compression quality, spoiler, caption | PhotoAlbumPickerActivity; PhotoPickerActivity | Full | P1 | Partial |
| MED-04 | Web image search | query, select, loading, empty | PhotoPickerSearchActivity | Backend-dependent | P2 | Not started |
| MED-05 | File picker tab | storage browser, gallery files, recent, sort, search | Components/ChatAttachAlertDocumentLayout | Full | P1 | Partial |
| MED-06 | Music tab | list, preview play, empty state | Components/ChatAttachAlertAudioLayout; str NoAudioFiles | Full | P2 | Not started |
| MED-07 | Location tab and map | current, venues, live location duration; location and background permissions | LocationActivity; Components/ChatAttachAlertLocationLayout | Local simulation | P1 | Partial |
| MED-08 | Live location list and proximity alert | stop sharing, radius picker | Components/SharingLocationsAlert; Components/ProximitySheet | Local simulation | P2 | Not started |
| MED-09 | Contact tab and share sheet | search, choose fields, contacts permission | Components/ChatAttachAlertContactsLayout; Components/PhonebookShareAlert | Full | P1 | Partial |
| MED-10 | Poll and quiz creator | options, reorder, anonymous, multiple, quiz answer, limits, discard dialog | PollCreateActivity; Components/ChatAttachAlertPollLayout | Full | P1 | Partial |
| MED-11 | Poll voting, results, checklists | vote, retract, stop, voters, stats; add or tick tasks | Components/poll/sheets/PollStatisticsBottomSheet; TodoItemMenu | Local simulation | P2 | Partial |
| MED-12 | In-app camera | photo / video, flash, flip, pinch zoom | Components/ChatAttachAlertPhotoLayout; Components/ZoomControlView | Full | P1 | Not started |
| MED-13 | Full-screen media viewer | swipe, pinch / double-tap zoom, swipe down dismiss, shared-element open, menu, caption | PhotoViewer | Full | P0 | Done |
| MED-14 | Video player controls | seek preview, double-tap skip, hold 2x, speed, quality, PiP, cast | PhotoViewer; Components/VideoPlayer; Components/VideoPlayerSeekBar | Full | P1 | Not started |
| MED-15 | Photo and video editor | crop, rotate, filters, curves, blur, draw, text, stickers, undo, trim, mute, cover | Components/Crop/CropView; Components/PhotoFilterView; Components/Paint/Views/LPhotoPaintView | Full | P2 | Not started |
| MED-16 | Music player sheet | queue, repeat, shuffle, seek, search | Components/AudioPlayerAlert | Full | P2 | Not started |
| MED-17 | Self-destructing media viewer | hold / timed view, screenshot block | SecretMediaViewer | Local simulation | P2 | Not started |
| MED-18 | Sticker and emoji pack sheets | add, remove, share, preview, create sticker | Components/StickersAlert; Components/EmojiPacksAlert | Local simulation | P2 | Not started |

## Contacts and new conversations
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| CON-01 | Contacts list | sort by name or last seen, sections, invite, search | ContactsActivity; Components/ContactsEmptyView | Full | P0 | Done |
| CON-02 | Contacts permission flow | rationale, request, denied state, sync toggle | ContactsActivity; str PermissionNoContactsSharing | Full | P1 | Simulated |
| CON-03 | Add, edit and delete contact | phone or username, share my number, note | NewContactBottomSheet; ContactAddActivity | Local simulation | P0 | Partial |
| CON-04 | Invite friends | multi-select, SMS or share intent | InviteContactsActivity | Full | P2 | Partial |
| CON-05 | New message, group member picker | chips, search, limit reached | GroupCreateActivity; MultiContactsSelectorBottomSheet | Full | P0 | Partial |
| CON-06 | New group details | name, photo, auto-delete, member review | GroupCreateFinalActivity | Local simulation | P0 | Partial |
| CON-07 | New channel flow | info, public / private, link check, add subscribers | ChannelCreateActivity | Local simulation | P0 | Partial |
| CON-08 | New secret chat | start dialog, key exchange waiting state, identicon, self-destruct timer | ContactsActivity; IdenticonActivity | Local simulation | P2 | Not started |
| CON-09 | My QR code and scanner | themes, share, scan, camera permission | QrShare/QrShareActivity; CameraScanActivity | Full | P2 | Not started |

## Profiles and shared media
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| PRF-01 | User profile | collapsing header, photo pager, action buttons, info rows copy, block, share, delete | ProfileActivity; Components/ProfileGalleryView | Full | P0 | Partial |
| PRF-02 | Group and channel profile | members list, add, leave, mute, discussion, link | ProfileActivity | Local simulation | P0 | Partial |
| PRF-03 | Shared media tabs | media, files, links, music, voice, GIFs, groups, members; month headers, pinch grid, select, empty | Components/SharedMediaLayout; CalendarActivity | Full | P1 | Partial |
| PRF-04 | Member actions | promote, restrict, remove, tags | ProfileActivity; str SetAsAdmin, EditMemberTag | Local simulation | P1 | Not started |
| PRF-05 | Custom notifications per chat | mute durations, sound, vibration, priority | ProfileNotificationsActivity | Full | P2 | Not started |
| PRF-06 | Profile stories, albums, gifts, music | grid, pin, archive, albums, empty | Stories/ProfileStoriesView; Gifts/ProfileGiftsContainer | Local simulation | P2 | Not started |

## Groups, channels, communities, administration
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| GRP-01 | Edit group / channel | name, photo, description, discard dialog, delete and leave | ChatEditActivity | Local simulation | P1 | Partial |
| GRP-02 | Type and public link | public / private, username availability, restrict saving | ChatEditTypeActivity; ChatLinkActivity | Local simulation | P2 | Not started |
| GRP-03 | Invite links and QR | create with limit / expiry, revoke, joined list, join dialog | ManageLinksActivity; Components/JoinGroupAlert | Local simulation | P2 | Not started |
| GRP-04 | Join requests | approve, decline, empty state | MemberRequestsActivity; Components/MemberRequestsBottomSheet | Local simulation | P2 | Not started |
| GRP-05 | Members, admins, banned, permissions | rights toggles, slow mode, search, custom title | ChatUsersActivity; ChatRightsEditActivity | Local simulation | P1 | Not started |
| GRP-06 | Reactions, colour, stickers, history settings | choose allowed reactions and appearance | ChatReactionsEditActivity; ChannelColorActivity; GroupStickersActivity | Local simulation | P2 | Not started |
| GRP-07 | Recent actions log | filters, expandable events, empty | ChannelAdminLogActivity | Local simulation | P2 | Not started |
| GRP-08 | Topics (forums) | enable, topic list, create / edit, icon, close, pin, view as chat | TopicsFragment; EnableTopicsActivity | Local simulation | P1 | Not started |
| GRP-09 | Channel posts and comments | views, signatures, discussion thread, direct messages | ChatActivity; PostSuggestionsEditActivity | Local simulation | P1 | Partial |
| GRP-10 | Statistics and message statistics | charts zoom, toggle series, loading, unavailable | StatisticActivity; MessageStatisticActivity; Charts/LinearChartView | Backend-dependent | P2 | Not started |
| GRP-11 | Communities | create, edit, link chats, pending requests | community/CommunityCreateActivity; community/CommunitySheet | Local simulation | P2 | Not started |

## Calls
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| CAL-01 | Call log | all / missed, delete, clear, empty, call-back | CallLogActivity | Local simulation | P1 | Partial |
| CAL-02 | One-to-one voice / video screen (UI) | incoming, ringing, connected, mute, speaker, flip, swipe answer, PiP, emoji key | VoIPFragment; Components/voip/VoIPPiPView | Local simulation | P1 | Partial |
| CAL-03 | Real call media and signalling | encrypted audio / video, incoming full-screen call | Components/voip/VoIPHelper | Backend-dependent | P2 | Not started |
| CAL-04 | Call permissions and rating | mic, camera, bluetooth, overlay, full-screen intent; rate and report | Components/voip/VoIPHelper; Components/BetterRatingView | Full | P2 | Not started |
| CAL-05 | Group calls, video chats, live streams | participants, raise hand, screen share, schedule, join sheet, messages | GroupCallActivity; Components/JoinCallAlert; CreateGroupCallSheet | Backend-dependent | P2 | Not started |

## Stories
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| STO-01 | Story viewer | tap next / previous, hold pause, swipe between peers, swipe down close, reply, react | Stories/StoryViewer; Stories/PeerStoriesView | Local simulation | P1 | Partial |
| STO-02 | Story composer | camera, gallery, collage, dual camera, edit, caption, drafts | Stories/recorder/StoryRecorder | Full | P2 | Partial |
| STO-03 | Audience and publishing | privacy sheet, duration, upload progress, failure retry | Stories/recorder/StoryPrivacyBottomSheet; Stories/StoriesController | Local simulation | P2 | Not started |
| STO-04 | Viewers, stealth mode, live stories | viewer list, anonymous view, live comments | Stories/StealthModeAlert; Stories/LivePlayer | Backend-dependent | P2 | Not started |

## Settings
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| SET-01 | Settings root and search | profile header, QR, grouped rows, search, log out, version long-press | SettingsActivity; Cells/SettingsSearchCell | Full | P0 | Partial |
| SET-02 | Edit profile, name, username, bio, birthday, photo | validation, availability, colour, date picker, crop | UserInfoActivity; ChangeNameActivity; ChangeUsernameActivity; Components/ImageUpdater | Local simulation | P0 | Partial |
| SET-03 | Name and profile colour, emoji status | previews, picker | PeerColorActivity; SelectAnimatedEmojiDialog | Local simulation | P2 | Not started |
| SET-04 | Notifications and sounds | per-type toggles, exceptions, in-app options, badge, reset; notification permission | NotificationsSettingsActivity; NotificationsCustomSettingsActivity | Full | P1 | Partial |
| SET-05 | Sound picker | system and uploaded tones, preview | NotificationsSoundActivity | Full | P2 | Not started |
| SET-06 | Local notifications | channels, reply / mark read actions, tap to open chat | NotificationsSettingsActivity; str NotificationsPermissionAlertTitle | Local simulation | P1 | Not started |
| SET-07 | Push delivery from Telegram | background push | NotificationsSettingsActivity | Backend-dependent | P2 | Not started |
| SET-08 | Privacy and security root | rows with current values, delete-account timer, clear payments | PrivacySettingsActivity | Local simulation | P1 | Partial |
| SET-09 | Privacy rule screens (number, last seen, photo, bio, calls, forwards, groups, voice, messages, gifts, birthday, music) | everybody / contacts / nobody, exceptions picker | PrivacyControlActivity | Local simulation | P1 | Partial |
| SET-10 | Blocked users | add, unblock, empty | PrivacyUsersActivity | Local simulation | P1 | Done |
| SET-11 | Two-step verification setup | password, hint, recovery email, disable | TwoStepVerificationSetupActivity | Local simulation | P2 | Not started |
| SET-12 | Passcode settings and auto-delete default | set PIN, biometrics, auto-lock timer, message timer | PasscodeActivity; AutoDeleteMessagesActivity | Full | P1 | Partial |
| SET-13 | Devices and web sessions | current, others, detail sheet, terminate | SessionsActivity; SessionBottomSheet | Local simulation | P1 | Simulated |
| SET-14 | Data and storage | auto-download per network, save to gallery, streaming, reset, proxy entry | DataSettingsActivity; DataAutoDownloadActivity; SaveToGallerySettingsActivity | Full | P1 | Partial |
| SET-15 | Storage and network usage | calculating, pie chart, per-chat cleanup, keep-media, reset stats | CacheControlActivity; DataUsage2Activity; CachedMediaLayout | Full | P2 | Partial |
| SET-16 | Proxy | list, add, ping state, share link | ProxyListActivity; ProxySettingsActivity | Local simulation | P2 | Not started |
| SET-17 | Chat settings | text size preview, bubble radius, themes, night mode, app icon, swipe gesture, list view, toggles | ThemeActivity; LauncherIconController | Full | P0 | Partial |
| SET-18 | Theme editor and cloud themes | colour picker, preview, export, share | ThemePreviewActivity; Components/ThemeEditorView; ThemeSetUrlActivity | Full | P2 | Not started |
| SET-19 | Wallpapers | gallery, patterns, colours, blur and motion | WallpapersListActivity; ThemePreviewActivity | Full | P2 | Partial |
| SET-20 | Chat folders editor | create, include / exclude, icon, reorder, recommended, share folder | FiltersSetupActivity; FilterCreateActivity; FilterChatlistActivity | Full | P1 | Partial |
| SET-21 | Stickers and emoji management | reorder, archived, masks, suggestions | StickersActivity; ArchivedStickersActivity | Local simulation | P2 | Not started |
| SET-22 | Power saving | master slider by battery, per-effect toggles | LiteModeSettingsActivity | Full | P2 | Partial |
| SET-23 | Language | list, search, apply live, translation options | LanguageSelectActivity | Full | P1 | Not started |
| SET-24 | Help, FAQ, policy, ask a question | confirm dialog, open browser, support chat | SettingsActivity | Local simulation | P2 | Partial |
| SET-25 | Log out and delete account | alternatives page, destructive confirm | LogoutActivity; str DeleteMyAccount | Local simulation | P1 | Partial |
| SET-26 | Saved Messages | self chat, tags, view as chats | ChatActivity; str SavedViewAsChats | Full | P1 | Partial |

## Bots, monetisation, extras
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| EXT-01 | Bot chat controls | start button, command menu, reply and inline keyboards, callback alerts | bots/BotCommandsMenuView; bots/BotKeyboardView | Local simulation | P2 | Partial |
| EXT-02 | Mini apps and attach-menu bots | web sheet, main button, permission prompts, disclaimer | bots/BotWebViewSheet; WebAppDisclaimerAlert | Backend-dependent | P2 | Not started |
| EXT-03 | Premium and limit-reached sheets | feature carousel, plans, upsell | PremiumPreviewFragment; Components/Premium/LimitReachedBottomSheet | Local simulation | P2 | Not started |
| EXT-04 | Stars and gifts | balance, history, send gift, auctions, resale | Stars/StarsIntroActivity; Gifts/GiftSheet | Backend-dependent | P2 | Not started |
| EXT-05 | Payments, invoices, Passport | checkout forms, identity documents | PaymentFormActivity; PassportActivity | Backend-dependent | P2 | Not started |
| EXT-06 | Wallet (Gram / TON) | balance, send, stake, key backup | Wallet/WalletActivity | Backend-dependent | P2 | Not started |
| EXT-07 | Boosts and giveaways | levels, gift codes | BoostsActivity; Components/Premium/boosts/BoostPagerBottomSheet | Backend-dependent | P2 | Not started |
| EXT-08 | Business tools | hours, location, greeting, away, quick replies, links, chatbots | Business/OpeningHoursActivity; Business/QuickRepliesActivity | Local simulation | P2 | Not started |
| EXT-09 | News feed tab | channel feed, hidden channels, settings | NewsActivity; NewsSettingsActivity | Local simulation | P2 | Not started |

## System integration and cross-cutting states
| ID | Screen / feature | Key interactions | Source evidence | Class | Pri | Status |
|---|---|---|---|---|---|---|
| SYS-01 | Incoming share, deep links, launcher shortcuts | share-to-chat picker, open tg:// links, invalid link error | LaunchActivity; LinkManager | Local simulation | P2 | Not started |
| SYS-02 | Home-screen widgets | configure chats or contacts | EditWidgetActivity | Full | P2 | Not started |
| SYS-03 | Import chat history | progress sheet, errors | Components/ImportingAlert | Backend-dependent | P2 | Not started |
| SYS-04 | Dialogs, bottom sheets, popup menus | drag dismiss, scrim, submenu swipe-back, destructive styling | ActionBar/AlertDialog; ActionBar/BottomSheet; Components/PopupSwipeBackLayout | Full | P0 | Partial |
| SYS-05 | Common loading, empty and error patterns | spinner, shimmer, empty sticker, error toast, retry | Components/EmptyTextProgressView; Components/BulletinFactory | Full | P0 | Partial |
| SYS-06 | Permission denied pattern | rationale, denied dialog with Open Settings | BasePermissionsActivity; str PermissionOpenSettings | Full | P0 | Not started |
| SYS-07 | Forced update, frozen account | blocking screen, explanatory sheet | Components/BlockingUpdateView; AccountFrozenAlert | Local simulation | P2 | Not started |
| SYS-08 | Motion, haptics, sound, accessibility, RTL | press bounce, Lottie icons, theme circular reveal, screen reader labels | Components/ButtonBounce; Components/ThemeRevealView; strings AccDescr* | Full | P1 | Partial |
