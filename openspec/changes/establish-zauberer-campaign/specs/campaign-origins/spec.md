# Campaign origins

## Purpose

The mage's reasons for seeking power shape the people, history and conflicts they encounter from the first winter morning through the end of the campaign.

## ADDED Requirements

### Requirement: Playable motive before generation

The game SHALL open in a fixed first-person bedchamber vignette. Players SHALL express whom or what they care about and what price they would pay, see the resulting vow, and have a chance to revise it before any campaign-specific world, history, people, rivals or magic procedures are generated.

#### Scenario: Change one's mind

- **WHEN** the player handles a keepsake, changes their response and revisits the vow
- **THEN** the revised motive is shown while the generation count for campaign content remains zero.

#### Scenario: First look outside

- **WHEN** the player accepts the vow
- **THEN** generation runs once and the window reveals the resulting village and landscape from the top of the tower.

### Requirement: Consequences of a vow

Each supported motive SHALL determine a person or institution, a past event, an interested faction and a victory condition. The campaign SHALL support rescue, dominion, investigation and defence.

#### Scenario: Rescue and defence

- **WHEN** two campaigns use the same base seed with a rescue vow in one and a defence vow in the other
- **THEN** the first has a missing loved one, evidence of their passage and a way home from the deepest circle of Hell, and the second has an exposed settlement, witnesses to a breach and a way to secure it.

#### Scenario: Dominion and investigation

- **WHEN** players pursue dominion and investigation respectively
- **THEN** one can found an enduring seat of rule and the other can demonstrate a theory through independently repeatable experiments.

### Requirement: Reproducible campaign identity

The same generator version, content set, seed and accepted vow SHALL produce the same initial people, history, magical laws, clues and objective links. Opening a save SHALL preserve discoveries and established laws.

#### Scenario: Return to the bench

- **WHEN** the player notes a successful procedure, leaves and restores the campaign
- **THEN** the procedure still produces the documented effect under the recorded conditions.

#### Scenario: Choose a world seed for a new mage

- **WHEN** a player enters a whole-number seed from 0 to 1,000,000,000 in the web New Game dialog or supplies `--world-seed` to the native launcher
- **THEN** the player wakes in the opening bedchamber. The entered number becomes the exact world seed when the player accepts the vow.
- **AND** choosing the same seed, vow, price and tower layout with the same game content reproduces the initial generated world, with fresh inventory, time, discoveries and a separate campaign identity.

#### Scenario: Replace an existing campaign

- **WHEN** a player starts a new game with a living checkpoint and closes the game before accepting a new vow
- **THEN** the earlier campaign can resume.
- **AND** once the new vow is saved, reopening resumes the new mage.

### Requirement: Rival progress and personal endings

AI rival mages SHALL pursue identifiable goals using spent in-world time and traceable resources. A player SHALL be able to observe the consequences of rival progress, fulfil their own vow and continue using the tower after its resolution.

#### Scenario: A competing claim

- **WHEN** a rival purchases a manuscript during the player's expedition
- **THEN** the seller can explain where it went and a viable route to the necessary knowledge remains.

#### Scenario: The winter commission

- **WHEN** the mage lodges two independent calorimeter trials at the village guild, using fresh water charges of 100 and 250 grams
- **THEN** the clerk records the time after checking both measured energy transfers, and the first valid claimant can collect the single binder prize.
- **WHEN** another mage obtains two measured trials using their supplies and reaches the guild first
- **THEN** the register bears that mage's name and seal, and the player's later measurements are still admitted.

#### Scenario: Time at the table

- **WHEN** the player pauses in the journal, closes the game and later resumes
- **THEN** rival clocks retain their values. Spending a day travelling or researching then advances any rival projects with the required resources.

### Requirement: Death ends a campaign

Death SHALL permanently end the current campaign in the game's save and resume flow. The next mage SHALL begin with the opening motive interaction and receive a fresh world, history and magical procedures. The new mage SHALL have their own inventory and notebook.

#### Scenario: New mage after a fatal expedition

- **WHEN** a mage dies away from the tower, the player closes the game, then opens it again
- **THEN** the dead campaign cannot be resumed through an older checkpoint. Starting again opens the ungenerated bedchamber. Accepting the new vow generates a new world identity and an empty personal research record.
