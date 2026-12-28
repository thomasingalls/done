# People, permission and secrecy

[Words, rules and columns](../1039-scope.md). Bold marks the twenty lines to read first.

## Permission

"Removed" means having lost a right. It may be every right, or only the right to read, change or manage one part.

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| **RIGHTS-1** | An edit takes effect only if its author held a right to that exact effect. | Mallory may edit only the notes section, and her change to the budget appears. | cheating member, relay | Lean |
| RIGHTS-2 | Every replica checks for itself, from evidence, that an edit's author was allowed to make it. | Mallory may only read, and she signs a deletion. Replicas apply it because the signature is genuine. | cheating member | Lean |
| RIGHTS-3 | Being able to read never gives the ability to change. | Mallory has what opens the text. She uses it to seal an insertion, and Bob accepts it. | cheating member | Lean |
| RIGHTS-4 | No group of participants can give anyone more than that group was given. | Mallory may change one section and gives a friend rights over the whole document. | cheating member | Lean |
| **RIGHTS-5** | Replicas holding the same evidence agree on who may do what, even when permissions were changed at the same time. | Alice removes Bob while Bob, offline, adds Dana. Carol counts Dana as a member and Alice does not. | everyone | Lean |
| RIGHTS-6 | On any replica that knows of a removal, claiming not to have known of it never gets the removed person's edit accepted. | Mallory learns she was removed, signs an edit saying she had not heard, and Carol, who knows of the removal, shows it. | removed member | Lean |
| RIGHTS-7 | An edit by a removed person that the removal does not account for meets one stated fate, the same everywhere. | Alice shows Bob's last offline paragraph. Carol hides it. | removed member, absence | Lean |
| RIGHTS-8 | Work its author was permitted to do, and that whoever removed them had already received, still counts after the removal. | Bob writes on Monday and Alice reads it. She removes him on Tuesday, and on Carol's device the paragraph is gone. | removed member, relay | Lean |
| RIGHTS-9 | Removing a person never removes other people's work, unless it changes an item that was excluded with them. | Alice removes Mallory and Carol's unrelated paragraph disappears. | removed member | Lean |
| RIGHTS-10 | Excluding an edit, or removing a person, never undoes a deletion or erasure by an edit that still counts, whatever else that one covered. | Alice deletes two private notes at once, Bob's and Carol's. Bob is removed, her deletion falls with his note, and Carol's note shows again. | cheating member, removed member | Lean |
| RIGHTS-11 | If an excluded edit counts again, every replica restores it alike, and it never beats changes made by people who knew it was excluded. | Bob is removed and reinstated. One device shows his paragraph and another cannot. | everyone | Lean |
| RIGHTS-12 | An old permission that arrives late never gives back access that a known removal ended. | Bob is removed. An invitation signed for him last year arrives late, and he is a member again. | removed member, relay | Lean |
| RIGHTS-13 | Nobody can restore their own access, and nobody can remove someone placed above them. | Mallory, removed by Alice, signs a removal of Alice with an earlier date and is an administrator again. | removed member | Lean |
| RIGHTS-14 | People changing permissions at the same time can never leave a document that nobody can manage. | The only two administrators remove each other while offline. | honest, cheating member | Lean |
| RIGHTS-15 | A document can name in advance who takes over managing it if the people who manage it never return. | The only manager dies. The other five can never admit anyone, or cut off his stolen phone. | absence | Lean |
| RIGHTS-16 | No member without the right to remove others can stop a permitted person from reading or writing. | While Carol is offline, Mallory publishes a broken set of new keys, and Carol can never get back in. | cheating member | Lean |
| RIGHTS-17 | Different people can have different rights over different parts of one document, down to a single item. | An attendance list has one entry per person, and nothing can stop Mallory from marking Alice as attending. | cheating member | Lean |
| RIGHTS-18 | Authority passed to an agent or helper ends when the authority of whoever passed it on ends. | Bob is removed and his bot keeps posting. | removed member | Lean |
| RIGHTS-19 | Whoever removes a person or device is shown beforehand whom it admitted, and decides which of them stay. | A thief adds his laptop from Alice's phone. She removes the phone, and the laptop goes on reading. | thief, removed member | Lean |
| RIGHTS-20 | Only someone with the right to admit can cause any person, device or key to be treated as a participant. | The relay adds "Bob's new phone" and Alice's device starts sealing to it. | relay, cheating member | Lean |
| RIGHTS-21 | Nobody is told that a key belongs to a named person until that person has confirmed it by a path the adder does not control. | Mallory admits "Bob" with a key she made herself, and reads everything sent to him. | cheating member, relay | argument |
| RIGHTS-22 | An application can require that a person agrees before anyone sees them listed as a member. | Mallory adds Bob to an incriminating document. Everyone sees him listed, and he was never asked. | cheating member | Lean |
| RIGHTS-23 | An invitation that is known to be used or withdrawn admits nobody else. | Alice's invitation to Dana stays in an old chat. A year later a stranger finds it and joins. | relay, outsider | Lean |
| RIGHTS-24 | Offline edits by someone still permitted stay acceptable after others change members, keys or history. | Alice removes Dave. Carol, away and still a member, returns and her three edits are refused. | absence | Lean |
| RIGHTS-25 | Retrying an interrupted invitation or removal completes the same change and never starts a competing one. | The confirmation of Alice's invitation is lost, she invites Dana again, and the two attempts block each other. | interruption | Veil |
| RIGHTS-26 | An interrupted invitation, removal or key change is shown as unfinished, never as done or as never asked for. | The program dies halfway through removing Bob's tablet. After a restart nothing mentions it, and the tablet still receives everything. | interruption | Veil |
| RIGHTS-27 | While a membership change is undecided, existing members keep reading and editing. | An invitation is stuck, and two long-standing members cannot see each other's typing. | relay | Lean |
| RIGHTS-28 | If honest people who may change membership can keep exchanging what they know, each invitation or removal is eventually settled. | The relay first showed two members one invitation and two others another. Nobody can ever join. | relay | Veil |
| RIGHTS-29 | When people disagree about whether content should be hidden, the rules name someone able to settle it, and say what shows meanwhile. | An owner signs both "hide this note" and "show it". Nobody may choose, and devices show different pages. | cheating member | Lean |
| RIGHTS-30 | A person can shut out one of their own devices from another one, without anyone's approval and without losing their own place. | Alice's phone is stolen on Friday. Only the administrator can remove it, and he is away until Monday. | thief, absence | Lean |
| RIGHTS-31 | Anyone can leave by their own act, and nobody who knows of it seals anything more to them. | Dave leaves the club and deletes the app. His old tablet goes on receiving everyone's writing for years. | honest, thief | Lean |
| RIGHTS-32 | A removed device that reaches someone who knows learns of its removal, and stops claiming to be up to date. | Bob's tablet says "synced" for months while the document moves on. | removed member | Veil |

## Secrecy

A shown value cannot be taken back. An accepted edit can. So secrecy needs its own rule for the moment of release.

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| **SECRET-1** | From everything it handles, alters, invents or withholds, a relay learns nothing about a document except the facts listed as visible to it. | Two documents have equal sizes and times and differ by one word. The relay knows which is which. | relay | Lean, argument |
| SECRET-2 | That list never includes content, or any label a person chose, such as the name of a field or document. | The text is hidden, but the relay can read that the document is called "Divorce". | relay | Lean |
| SECRET-3 | That list never includes who a document's members are. | The relay can list everyone who belongs to a support group's document. | relay | Lean, argument |
| SECRET-4 | Neither that list nor the sizes on it tell what kind of change an edit, cursor or request makes, or which item inside a requested group it concerns. | From stored records the relay learns that Bob's edit changes the sentence Alice wrote yesterday. | relay | Lean |
| SECRET-5 | For the library and each type, everything each kind of reader and service can learn beyond the content it may read is listed before use, exactly enough to be tested. | The author of a poll type learns after release that the relay could see who voted. | everyone | Lean, review |
| SECRET-6 | The list for a reader never includes withheld content, except what a type's permitted answers already settle. | The library lists "deleted sentences" among the things newcomers can learn, so every promise is kept while Dana reads them. | newcomer, limited reader | Lean |
| **SECRET-7** | A participant learns nothing about content withheld from them beyond that list, even by comparing everything they ever receive. | Dana sees a total of 10, then 7, and knows Alice's hidden amount was 3. Nothing had said she could work that out. | newcomer, limited reader | Lean, argument |
| SECRET-8 | Nothing visible to someone who may not read a value lets them confirm a guess at it, beyond the answers its type declares it gives. | Each deleted letter leaves a code computed from the letter. Dana computes the code for all 26 letters and finds the match. | newcomer, relay | Lean, argument |
| SECRET-9 | These limits hold against people who pool what they have, none of whom may read the content alone, beyond what their permitted answers add up to. | The relay kept last month's data and Dana can read today's. Together they open a deleted paragraph. | relay, newcomer, removed member | Lean, argument |
| SECRET-10 | Access to one part of a document gives no ability to read another part. | Dana is given the Wi-Fi password and can open the bank login in the same vault. | limited reader | Lean, argument |
| SECRET-11 | Whoever admits a reader sees what past and deleted content is included before anything is sent. | Alice invites Dana and learns afterwards that the invitation included last year's drafts. | honest | Lean |
| SECRET-12 | A new reader receives no more of the past than the invitation says, and an inviter cannot include more than they may share. | Bob may read only the current text. He invites Dana with "everything", and she reads what he cannot. | newcomer, cheating member | Lean |
| SECRET-13 | Honest software shows a reader content only after taking into account every deletion and removal that the declared rule counts. | Alice's deletion is confirmed. The confirming device is restored from an older backup and shows the text to Dana. | relay, absence, restored copy | Lean |
| SECRET-14 | A person who deletes something can learn whether it is certain to be kept from the next person admitted. | Alice deletes x offline and the screen says deleted. Dana joins meanwhile and reads it. Alice had no warning. | absence | Lean |
| SECRET-15 | Being given access never lets someone open drafts, rejected proposals or abandoned attempts. | Alice throws away a draft. Dana joins, and what she is given opens the draft as well. | newcomer, relay | Lean |
| SECRET-16 | Supplying missing evidence never shows anyone content they may not read. | Dana's device asks for proof that a sentence was deleted. Carol's device answers by sending the sentence. | newcomer | Lean |
| **SECRET-17** | A reader who loses access cannot open anything it covered that is first sent by someone who knows, including writing queued earlier. | Carol queues a sentence offline, learns that Bob was removed, then syncs. Bob opens it. | removed member | Lean, argument |
| SECRET-18 | Removed readers stay shut out when several are removed at once by different people and share what they kept. | Alice removes Bob while Carol removes Mallory. Together they read Dave's next sentence. | removed member | argument |
| SECRET-19 | Once members know of a removal, their devices send the removed person nothing that shows who joins or writes later. | Bob was removed in March. In April his tablet still receives the statement that Dana joined. | removed member | Lean |
| SECRET-20 | After a device replaces its secrets and others learn of it, whoever copied the old ones can open nothing written from then on. | Mallory copied Alice's phone on Monday. Alice replaced its secrets on Tuesday. Mallory reads Wednesday. | thief | argument |
| SECRET-21 | Secrets taken from one device let the thief act only as that device. | Mallory takes Alice's phone and produces edits marked as from her laptop. | thief | argument |
| SECRET-22 | Writing on a restored or cloned device weakens nothing that either copy has sealed. | The laptop and its restored copy each write a sentence. From the two messages the relay learns words of both. | restored copy, relay | argument |
| SECRET-23 | How a device reacts to something it cannot open or accept tells an observer nothing about its secrets or content. | The relay sends specially made messages, watches which cause an error, and after enough tries knows the password. | relay | argument, test |
| SECRET-24 | Saving space never makes visible sizes depend on whether one person's text matches another's. | Mallory sends Alice a message containing "token=7". Alice's next saved copy is smaller than with "token=8", so the token is 7. | relay, outsider | argument, test |
| SECRET-25 | Moving an item, or releasing a draft, to new readers does not reveal its earlier contents to them unless the person doing it asks. | A journalist types a name, deletes it and releases the draft. The editor can recover the name. | newcomer | Lean |
| SECRET-26 | Current readers can list everyone and everything able to open new content, and that list matches the permissions the writer then knew. | The list shows Alice and Bob. A backup key added by the service also receives everything. | relay, cheating member | Lean |
| SECRET-27 | No content, secret or reusable credential ever appears in an error or a log. | A failed edit throws an error that quotes the sentence, and the crash reporter uploads it. | outsider | test |
| SECRET-28 | Where an application turns on local protection, a copied locked device reveals no content without the separate unlocking secret. | A copied disk contains a word index listing "divorce". | thief | argument, test |
| SECRET-29 | Once an erasure is reported complete on a device, whoever next holds it can neither read the content nor act with the rights that went with it. | Alice erases a document and sells the laptop. The buyer opens the app and is still a member. | thief | Lean, argument |
| SECRET-30 | Every honest replica that learns of an erasure eventually cannot reproduce the content, once nothing declared can overturn or forbid it. | An address is erased, yet every laptop still holds it in retained history. | absence | Lean, Veil |
| SECRET-31 | The person who erased something can see which known devices and stored copies have not confirmed it. | The app says Alice's address is erased. Dave's tablet and a recovery copy from March still hold it. | absence, restored copy | example |
| SECRET-32 | The application can see how much writing a thief of each device could open. | A laptop has been in a drawer for a year. A thief opens the whole year, and no screen showed the risk. | thief | example |
| SECRET-33 | Code an application adds, such as a type or plug-in, reaches only the content it was handed, never secrets or other documents. | A chart plug-in added to one board opens Alice's diary. | hostile code | test |

## Joining, returning and recovering

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| JOIN-1 | Who wrote it, whether it was allowed, whether it follows from its history, how complete it is and how recent it is are never reported as one another. | A genuine signature makes the library call a copy complete and current. | cheating member, relay | Lean |
| JOIN-2 | Someone denied part of the past can still check that what they were given is valid, without taking any member's word. | Mallory admits Dana and hands her a copy that breaks the rules. Dana's device accepts it because a member sent it. | cheating member | Lean |
| JOIN-3 | Someone denied part of the past makes the same decisions about later edits as someone who can read it. | Carol's late edit concerns a deleted sentence. Bob accepts it and Dana refuses it. | newcomer | Lean |
| JOIN-4 | A newcomer is told what they must take on trust to begin, from whom, and why that person may supply it. | Dana's device took Bob's word for who founded the document, and nothing on screen says so. | cheating member, relay | Lean, review |
| JOIN-5 | The right to admit someone gives no power to vouch for the document they are shown. | Mallory may invite people. She gives Dana a copy that omits a deletion, and that settles it. | cheating member | Lean |
| JOIN-6 | A newcomer with one honest list of what exists detects any copy that omits or alters part of it. | Alice tells Dana that a deletion exists. The copy lacks it and Dana accepts it. | cheating member, relay | Lean |
| JOIN-7 | A genuine but old answer, sent again, is never taken as the answer to a newcomer's request. | Dana asks what the document holds now. The relay replays the genuine answer Alice gave someone last month. | relay | Lean |
| JOIN-8 | A device never moves back from anything it still remembers to something older. | The relay sends last week's copy and Carol's colleagues' edits vanish. | relay | Lean |
| JOIN-9 | Nobody can present two different beginnings as the same document. | Dana is shown a document with the right name, founded by Mallory. | relay, cheating member | argument |
| JOIN-10 | A permitted device can catch up after any absence, and nothing it had not sent is lost. | A laptop returns after a year and can never receive again. | absence | Lean, Veil |
| JOIN-11 | What a new device was given to start from stays obtainable by anyone who needs it to check that device's edits, even if its supplier is lost. | A laptop sets up a phone and is destroyed. The phone edits, and nobody can accept the edits. | absence | Veil |
| JOIN-12 | Every permitted reader can eventually read everything they are entitled to, once they can reach an honest holder of it. | Dana was admitted to this month's notes. Alice has them and is online, and Dana sees "cannot open" for ever. | relay, interruption | Lean, Veil |
| **JOIN-13** | With a stored sealed copy and a recovery secret, a person regains what they could read and do, with no old device and no original service. | Alice, the only manager, recovers on a new phone. She can read everything, and nobody is left who may let that phone write. | absence, relay | Lean |
| JOIN-14 | Someone holding one of a person's devices can never shut that person out for good while they still have their recovery secret. | A thief uses Alice's unlocked phone to remove her laptop and replace her recovery code. She can never get back in. | thief | Lean |
| JOIN-15 | Nobody else can add or change a way of recovering a person's documents. | The storage service adds a second recovery code to Alice's account and reads everything with it. | relay, cheating member | argument |
| JOIN-16 | Nobody can pass off an invented backup as a person's own. | An attacker invents a document and seals it so that Alice's recovery code opens it. She believes it is hers. | relay, outsider | argument |
| JOIN-17 | Replacing an exposed recovery secret protects everything written afterwards by anyone who knows of the replacement. | The code was photographed and replaced, and everyone was told. Next week's writing still opens with the photograph. | thief | argument |
| JOIN-18 | Before anything is lost, the application can tell separately whether another copy exists elsewhere and whether another way to open it does. | The screen says backed up. The sealed copy is safe, but the only way to open it was on the stolen phone. | absence, thief | Lean |
