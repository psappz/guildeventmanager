# GuildEventManager 1.3.0

### Marketplace: new professions page
- **Everything in one page, few graphics:** left the professions of the guild (persons · best skill, missing ones in red) and an overview, in the middle the recipes of the chosen profession, right the chosen recipe, at the bottom the selection.
- **Every recipe of a profession,** also the ones nobody in the guild knows, in two groups ("the guild can make" / "the guild lacks"), with filters all · guild · missing · buyable.
- **The chosen recipe:** materials with the guild stock, who in the guild can make it (online first, Whisper) and where it comes from: trainer, vendor (limited supply, link into RecipeManager), drop, quest, auction house price (search in the AH).
- **Search** finds recipes and materials in every profession.
- **Selection:** tick recipes, type or change the number (the close button removes a line), and the materials are added up with what is missing; post it in guild chat or make an Auctionator shopping list.
- **Overview:** which professions the guild has and lacks, and the recipes only one person knows, per person.
- **Poisons** are kept like every other profession and shown in the language of each client (an English client showed "Gifte").
- **Data from the addons that are there:** AtlasLoot (trainer recipes, materials, skill), QuestieDB (recipe items, vendors, drops, quests), RecipeManager (limited supply, vendor places, link into its recipe page) and Auctionator (prices, shopping list). The page says which are found; the tooltip says what is missing without the others.

### Fixes
- **Renamed or departed mains:** a main that is no longer in the guild (renamed, left) is no person any more. Its characters in the guild form the person, the best rank becomes the main; the own client takes the logged-in character as main. Before, members' lists showed the old name in lower case with the rank of another character of the person.
