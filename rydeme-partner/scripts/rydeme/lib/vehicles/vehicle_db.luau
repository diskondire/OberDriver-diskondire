--!strict
-- 1.0.2.1 model keys from VISE v0.9.0, docs/re-deep/scarlett-1.0.2.1-assets.json.
-- Keep u64 handles as strings. Rank is a gameplay choice. XL depends on physical capacity.
-- Use "Blocked" to deny a model. Safety checks always take precedence.
local eligibility = {
    ["0x81BDC927EE9C8D03"] = { name = "Bravado Bison", rank = "Economy" }, -- vise-validate: model-hash
    ["0x090032E09079F6FE"] = { name = "Bravado Bison 1800", rank = "Economy" }, -- vise-validate: model-hash
    ["0x8F3AF4A6D6096AE5"] = { name = "Bravado Bison 3800", rank = "Economy" }, -- vise-validate: model-hash
    ["0x6034E585C058FD02"] = { name = "'95 Bravado Bison", rank = "Economy" }, -- vise-validate: model-hash
    ["0x9F29DF31FB88898F"] = { name = "'95 Bravado Bison 900", rank = "Economy" }, -- vise-validate: model-hash
    ["0x5003005B5D442414"] = { name = "'84 Declasse Bobcat XL", rank = "Economy" }, -- vise-validate: model-hash
    ["0x72FF33CB56CBAFCB"] = { name = "Vapid Caracara 4x4", rank = "Economy" }, -- vise-validate: model-hash
    ["0xDEAC79748CD8CB2C"] = { name = "Karin Contender", rank = "Economy" }, -- vise-validate: model-hash
    ["0xB9B9435DF4F32CE5"] = { name = "'55 Declasse Bobcat 500", rank = "Economy" }, -- vise-validate: model-hash
    ["0x65A46D35B8A9CFAD"] = { name = "'70 Vapid Ganado", rank = "Economy" }, -- vise-validate: model-hash
    ["0xA3BA78A119B73731"] = { name = "Vapid Guardian TX2", rank = "Economy" }, -- vise-validate: model-hash
    ["0xF8725D4D916C3935"] = { name = "Vapid Montagne Pickup", rank = "Economy" }, -- vise-validate: model-hash
    ["0x2C53994D504CB073"] = { name = "Vapid Reclaimer", rank = "Economy" }, -- vise-validate: model-hash
    ["0x272CFEA2B47C0A26"] = { name = "'70 Vapid Reclaimer", rank = "Economy" }, -- vise-validate: model-hash
    ["0x5414B212485DF7C9"] = { name = "Vapid Sandking XL", rank = "Economy" }, -- vise-validate: model-hash
    ["0x0BC314DB3E5FF14F"] = { name = "Vapid Sandking XT", rank = "Economy" }, -- vise-validate: model-hash
    ["0xB74B3DC9EF39491E"] = { name = "'81 Declasse Walton", rank = "Economy" }, -- vise-validate: model-hash
    ["0x3A3B70BC9FAEDEE9"] = { name = "'67 Declasse Yosemite", rank = "Economy" }, -- vise-validate: model-hash
    ["0x896C98E9E590C2EB"] = { name = "Declasse Yosemite 1500", rank = "Economy" }, -- vise-validate: model-hash
    ["0xE72C86983FEF4C16"] = { name = "Vapid Lowline", rank = "Economy" }, -- vise-validate: model-hash
    ["0x72373068D9E0599E"] = { name = "'98 Vapid Stanier", rank = "Economy" }, -- vise-validate: model-hash
    ["0x334A71C4C0F2E29E"] = { name = "Albany Primo", rank = "Economy" }, -- vise-validate: model-hash
    ["0x64C00B97DCD65192"] = { name = "Bravado Aphid", rank = "Economy" }, -- vise-validate: model-hash
    ["0x585D8E38D55ED8B4"] = { name = "Maibatsu Iota", rank = "Economy" }, -- vise-validate: model-hash
    ["0x3E06C57806FDECD2"] = { name = "Karin Asterope GZ", rank = "Economy" }, -- vise-validate: model-hash
    ["0xF859BABFBA9680C7"] = { name = "Karin Intruder", rank = "Economy" }, -- vise-validate: model-hash
    ["0xAFB9906D03F76A66"] = { name = "Bravado Sojourn", rank = "Economy" }, -- vise-validate: model-hash
    ["0x1226EFAFEE3CCE80"] = { name = "Declasse Granger", xl = true, rank = "Economy" }, -- vise-validate: model-hash
    ["0xBCAF15C845737BDD"] = { name = "Karin Vivanite", xl = true, rank = "Economy" }, -- vise-validate: model-hash
    ["0xD955DFF62D34D472"] = { name = "'20 Declasse Impaler", rank = "Comfort" }, -- vise-validate: model-hash
    ["0xBF0A70C52349C98F"] = { name = "Vapid Stanier G2", rank = "Comfort" }, -- vise-validate: model-hash
    ["0x0969E976D376E60B"] = { name = "Dundreary Landstalker XL", xl = true, rank = "Comfort" }, -- vise-validate: model-hash
    ["0x879E06ECBD2569E2"] = { name = "Bravado Gresley XT", rank = "Comfort" }, -- vise-validate: model-hash
    ["0xF6A2671DB763F034"] = { name = "Karin Allander", rank = "Comfort" }, -- vise-validate: model-hash
    ["0x973E6181F0D879DD"] = { name = "Obey Tailgater S", rank = "Comfort" }, -- vise-validate: model-hash
    ["0xF2126B1FE8E6E83C"] = { name = "Coil Raiden", rank = "Comfort" }, -- vise-validate: model-hash
    ["0x109C27150483CB0F"] = { name = "Bravado Dorado", rank = "Comfort" }, -- vise-validate: model-hash
    ["0x96CED66C211414ED"] = { name = "Vapid Aleutian", xl = true, rank = "Premium" }, -- vise-validate: model-hash
    ["0xAC66DA55BED1EB5F"] = { name = "Gallivanter Baller", rank = "Premium" }, -- vise-validate: model-hash
    ["0x40992EE4E6B8203D"] = { name = "Gallivanter Baller ST-D", rank = "Premium" }, -- vise-validate: model-hash
    ["0xE10EC77986103679"] = { name = "Albany Cavalcade XL", xl = true, rank = "Premium" }, -- vise-validate: model-hash
    ["0xEAA63C6E490A96D5"] = { name = "Declasse Granger 3600LX", xl = true, rank = "Premium" }, -- vise-validate: model-hash
    ["0xA50F1E0137DD851F"] = { name = "Vapid Montagne XL", xl = true, rank = "Premium" }, -- vise-validate: model-hash
    ["0x233129AD7F008CCF"] = { name = "Pfister Astron", rank = "Premium" }, -- vise-validate: model-hash
    ["0x910B1F8191B0BE04"] = { name = "Ocelot Jugular", rank = "Premium" }, -- vise-validate: model-hash
    ["0xE37CF089BDAFE9F0"] = { name = "Pfister Neon", rank = "Premium" }, -- vise-validate: model-hash
    ["0x98DF87F7F6F8963D"] = { name = "Übermacht Rebla GTS", rank = "Premium" }, -- vise-validate: model-hash
    ["0x503D4B6178ED53FF"] = { name = "Benefactor Schafter V12", rank = "Premium" }, -- vise-validate: model-hash
    ["0xA01897A6CC17886A"] = { name = "Pegassi Toros", rank = "Premium" }, -- vise-validate: model-hash
    ["0x4BAA0F622BBAB2AD"] = { name = "Benefactor XLS", rank = "Premium" }, -- vise-validate: model-hash
    ["0xFD47A5EC186F2E11"] = { name = "Albany V-STR", rank = "Premium" }, -- vise-validate: model-hash
    ["0xFC18BB001EEEAB2F"] = { name = "Benefactor Schafter S", rank = "Executive" }, -- vise-validate: model-hash
    ["0xDFEDAFE6AF0544CA"] = { name = "Buckingham Jubilee", rank = "Executive" }, -- vise-validate: model-hash
    ["0x94A0AD092C470C9D"] = { name = "LCC Avarus", rank = "Moto" }, -- vise-validate: model-hash
    ["0xBBE573F0B7DA49A8"] = { name = "Dinka Double-T", rank = "Moto" }, -- vise-validate: model-hash
    ["0x736D06980A834213"] = { name = "Nagasaki Carbon RS", rank = "Moto" }, -- vise-validate: model-hash
    ["0x10D323D555AC74DB"] = { name = "Maibatsu Sanchez", rank = "Moto" }, -- vise-validate: model-hash
} :: { [string]: { name: string, rank: string } }

-- Display-only additions. Never consult these for dispatch eligibility.
--[[
VISE 0.9.8, plugins/vise-menu/src/vehicle_catalog.hpp
MIT License

Copyright (c) 2026 letilav0
Copyright (c) 2026 ACDevkit and the Kerosene contributors (ped metadata)

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]
local names: {[string]:string} = {
    ["0x9132B1FA6B156C7C"] = "Progen Emerus", -- emerus (catalogue)  vise-validate: ignore
    ["0x53A3F4AE497E0C3B"] = "Piccia Furia", -- furia (catalogue)  vise-validate: ignore
    ["0xFC18EF4CCE88602D"] = "Grotti Itali RSX", -- italirsx (catalogue)  vise-validate: ignore
    ["0x5CC62112F58B4E42"] = "Taci Ragno", -- ragno (catalogue)  vise-validate: ignore
    ["0xC5DFEB180225A12A"] = "Pegassi Tempesta", -- tempesta (catalogue)  vise-validate: ignore
    ["0x98616824B640027A"] = "Truffade Thrax", -- thrax (catalogue)  vise-validate: ignore
    ["0xB6D4DCD1E5ACCBE0"] = "Pegassi Vitello", -- vitello (catalogue)  vise-validate: ignore
    ["0xE2DB600C92AC9F01"] = "Granforma Zorrusso", -- zorrusso (catalogue)  vise-validate: ignore
    ["0x81C17FD1616D25F4"] = "Declasse Akane", -- akane (binary)  vise-validate: ignore
    ["0xDA58F0E6EFC40711"] = "Obey Animus", -- animus (catalogue)  vise-validate: ignore
    ["0x4892BE1F9E76DE37"] = "Bravado Banshee", -- banshee (catalogue)  vise-validate: ignore
    ["0xAB50F48174204E80"] = "Grotti Carbonizzare", -- carbonizzare (catalogue)  vise-validate: ignore
    ["0x08B52B6B0C6D8F2C"] = "Dinka Chavos XS", -- chavosxs (catalogue)  vise-validate: ignore
    ["0xF061C09618DF81F2"] = "Pfister Comet S2", -- comet7 (catalogue)  vise-validate: ignore
    ["0xEAAF21F38026627D"] = "Invetero Coquette", -- coquette (catalogue)  vise-validate: ignore
    ["0x96F79E5E3405B7E9"] = "Invetero Coquette D10", -- coquette4 (catalogue)  vise-validate: ignore
    ["0x321B763D05866BAD"] = "Ubermacht Cypher", -- cypher (catalogue)  vise-validate: ignore
    ["0x23C17EE8ED35894A"] = "Obey 8F Drafter", -- drafter (catalogue)  vise-validate: ignore
    ["0xD3A19CECE719C563"] = "'90 Annis Elegy", -- elegy (catalogue)  vise-validate: ignore
    ["0xD8AD81C94214C243"] = "Fathom FR36", -- fr36 (catalogue)  vise-validate: ignore
    ["0x4C4015FEB328AF2C"] = "'85 Karin Futo", -- futo (catalogue)  vise-validate: ignore
    ["0xD9B8ECE077B55D68"] = "'92 Willard Grouse", -- grouse (catalogue)  vise-validate: ignore
    ["0x45F41128D3E3CCE2"] = "Pfister Growler", -- growler (catalogue)  vise-validate: ignore
    ["0xD97CB42A0C5CC67D"] = "Ascot Paragon", -- paragon (catalogue)  vise-validate: ignore
    ["0xF213540D1A44A7F7"] = "Maibatsu Penumbra", -- penumbra (catalogue)  vise-validate: ignore
    ["0xAB82B7E169E2278E"] = "'97 Maibatsu Penumbra FF", -- penumbraff (catalogue)  vise-validate: ignore
    ["0xCECE28CC3ED61D3E"] = "Benefactor Spritz", -- spritz (catalogue)  vise-validate: ignore
    ["0x370BE17E0B6B7ED5"] = "Dinka Sugoi", -- sugoi (catalogue)  vise-validate: ignore
    ["0x17E47FD641C94862"] = "Emperor Sultan", -- sultan (catalogue)  vise-validate: ignore
    ["0xCAD62DB35E82D608"] = "Emperor Vectre", -- vectre (catalogue)  vise-validate: ignore
    ["0x4D7D198C1208432D"] = "Reynolds Kit Car", -- wymankitcar (catalogue)  vise-validate: ignore
    ["0x2C2AED8CDC208C27"] = "'85 Dinka Blista", -- blista2 (catalogue)  vise-validate: ignore
    ["0xA7F6AF9F0637077C"] = "'95 Grotti Cheetah", -- cheetah2 (catalogue)  vise-validate: ignore
    ["0xD13C87879EDBAE35"] = "'88 Pfister Comet", -- cometretro (catalogue)  vise-validate: ignore
    ["0xD71B36A1BD18A62C"] = "'64 Invetero Coquette", -- coquette2 (catalogue)  vise-validate: ignore
    ["0x541613F9417C82BA"] = "'96 Pegassi Infernus", -- infernus2 (catalogue)  vise-validate: ignore
    ["0x7BC49229355A3150"] = "'64 Declasse Mamba GT", -- mambagt (catalogue)  vise-validate: ignore
    ["0x4956E53AFB9AE09A"] = "'85 Ubermacht Sentinel", -- sentinelclassic2 (catalogue)  vise-validate: ignore
    ["0x4491DD0C59FF2889"] = "'61 Sirius Sungrazer", -- sungrazer (catalogue)  vise-validate: ignore
    ["0x72439F02BA1A9AC3"] = "'67 Transgressor", -- transgressor (catalogue)  vise-validate: ignore
    ["0xF2AE22B4FF884488"] = "Bravado Bogan", -- bogan (catalogue)  vise-validate: ignore
    ["0x5E9E7A5F19DC7A1A"] = "'65 Albany Buccaneer", -- buccaneer (catalogue)  vise-validate: ignore
    ["0x4A107770FE63D53A"] = "'07 Bravado Buffalo", -- buffalo (catalogue)  vise-validate: ignore
    ["0x006FB8715D528CAE"] = "'19 Bravado Buffalo", -- buffalo6 (catalogue)  vise-validate: ignore
    ["0x6B51DDE796318472"] = "'65 Dundreary Chino", -- chino (catalogue)  vise-validate: ignore
    ["0xE0E74980BEB45423"] = "'59 Albany Devanity", -- devanity (catalogue)  vise-validate: ignore
    ["0xA6476A758597B199"] = "'72 Schyster Deviant", -- deviant (catalogue)  vise-validate: ignore
    ["0x01A1AE9AB2380F78"] = "Vapid Dominator", -- dominator (catalogue)  vise-validate: ignore
    ["0xC9B18CF6B7CCF553"] = "Vapid Dominator ASP", -- dominator7 (catalogue)  vise-validate: ignore
    ["0x72D7BF7ED381CA0C"] = "Vapid Dominator GT", -- dominator9 (catalogue)  vise-validate: ignore
    ["0x5C47104599AA0B25"] = "'65 Vapid Dominator", -- dominatorclassic (catalogue)  vise-validate: ignore
    ["0x1E4C5B339626C217"] = "Bravado Gauntlet Hellfire", -- gauntlet4 (catalogue)  vise-validate: ignore
    ["0x89A0FB6C8537830E"] = "'69 Bravado Gauntlet Custom", -- gauntlet5 (catalogue)  vise-validate: ignore
    ["0xD15B07BA93B816BD"] = "'50 Albany Hermes", -- hermes (catalogue)  vise-validate: ignore
    ["0x2F81C06CC0A606B0"] = "'32 Vapid Hustler", -- hustler (catalogue)  vise-validate: ignore
    ["0xA8F68CE7E46E0D83"] = "'95 Declasse Impaler SZ", -- impaler5 (catalogue)  vise-validate: ignore
    ["0x263BED25BE0A4AFA"] = "'80 Declasse Impaler", -- impaler6 (catalogue)  vise-validate: ignore
    ["0x3FF96578A9E94CCE"] = "'77 Albany Manana", -- manana (catalogue)  vise-validate: ignore
    ["0x7D409A35DAD5745B"] = "'77 Imponte Phoenix", -- phoenix (catalogue)  vise-validate: ignore
    ["0x0BF60E4074345147"] = "'72 Declasse Picador", -- picador (binary)  vise-validate: ignore
    ["0xFD7543F31248CA3A"] = "'82 Imponte Ruiner", -- ruiner (catalogue)  vise-validate: ignore
    ["0xC5101D817A676095"] = "'56 Vapid Slamvan", -- slamvan (catalogue)  vise-validate: ignore
    ["0x48AE8B3AD2BCF538"] = "'68 Classique Stallion", -- stallion (catalogue)  vise-validate: ignore
    ["0xE5735C4129014981"] = "'55 Vapid Stanier", -- stanier55 (catalogue)  vise-validate: ignore
    ["0x3D45E1E69EC09232"] = "'72 Declasse Tulip", -- tulip (catalogue)  vise-validate: ignore
    ["0x606B327520962239"] = "'78 Declasse Tulip M-100", -- tulip2 (catalogue)  vise-validate: ignore
    ["0x4D2A4F546914F0A4"] = "'74 Declasse Vamos", -- vamos (catalogue)  vise-validate: ignore
    ["0x30034415462A23E1"] = "Declasse Vigero ZX Convertible", -- vigero3 (catalogue)  vise-validate: ignore
    ["0x3907B800D6180FB1"] = "Schyster PMP 700", -- pmp700 (catalogue)  vise-validate: ignore
    ["0x72B512241F9BB986"] = "Vapid Shifter", -- shifter (catalogue)  vise-validate: ignore
    ["0xE35F4C932B2E9C3F"] = "Buckingham Windsor Drop", -- windsor2 (catalogue)  vise-validate: ignore
    ["0x460AE9E4BC7992D1"] = "Ubermacht APOC", -- zion2 (catalogue)  vise-validate: ignore
    ["0x6CA96923A869BA29"] = "'93 Dundreary Arcturus", -- arcturus (catalogue)  vise-validate: ignore
    ["0xE8C66FF6F335D9C2"] = "Clarion", -- clarion (catalogue)  vise-validate: ignore
    ["0x8DB3B5E206EACA67"] = "'85 Albany Emperor", -- emperor (catalogue)  vise-validate: ignore
    ["0x096412BE222F408B"] = "'98 Karin Feroci", -- feroci (catalogue)  vise-validate: ignore
    ["0xEBFC100021CE01E2"] = "'90 Willard Lasso", -- lasso (catalogue)  vise-validate: ignore
    ["0x071F190F26C024CC"] = "'83 Willard Moocher", -- moocher (binary)  vise-validate: ignore
    ["0xB0BE6E84D970FC62"] = "'71 Declasse Parkland", -- parkland (catalogue)  vise-validate: ignore
    ["0x2559BA9E0E35B891"] = "'95 Willard Trotter", -- trotter (catalogue)  vise-validate: ignore
    ["0xB30F87FE30CA5AC0"] = "Transient", -- willard (catalogue)  vise-validate: ignore
    ["0x78BDE0055076A5DE"] = "'85 Schyster Woodland", -- woodland (catalogue)  vise-validate: ignore
    ["0x1A57DBC37E9F7092"] = "BF Greta", -- greta (catalogue)  vise-validate: ignore
    ["0xFA7E8F53297907DC"] = "Nagasaki Tao", -- tao (catalogue)  vise-validate: ignore
    ["0x2E0B7176D1978A5C"] = "Benefactor Dubsta", -- dubsta (catalogue)  vise-validate: ignore
    ["0xBFB1B6CF400D352A"] = "Canis Mesa", -- mesa (catalogue)  vise-validate: ignore
    ["0xAB8A9425D879B1C4"] = "Vapid Montagne", -- montagne (catalogue)  vise-validate: ignore
    ["0x4F973E5E23201EB3"] = "'92 Mammoth Patriot", -- patriot3 (catalogue)  vise-validate: ignore
    ["0x2334AD44ED971FF4"] = "Benefactor Schutzen", -- schutzen (catalogue)  vise-validate: ignore
    ["0xAE4C6DB4025AB2FE"] = "'77 BF Bandito", -- bandito (catalogue)  vise-validate: ignore
    ["0xE1548070616D0EAA"] = "'73 Injection", -- bfinjection4 (catalogue)  vise-validate: ignore
    ["0xFDA9BEA1D416F987"] = "Mer-Can Blast", -- blast (binary)  vise-validate: ignore
    ["0xF72D33977C9E3BBB"] = "Nagasaki Street Blazer", -- blazer4 (catalogue)  vise-validate: ignore
    ["0xAEBBE86DFF3FAC68"] = "'82 Canis Crawler", -- crawler (catalogue)  vise-validate: ignore
    ["0x10B562DEC1E138AA"] = "'67 Dominator Buggy", -- dominatorbuggy (catalogue)  vise-validate: ignore
    ["0xA63BAA8E11CBBCFF"] = "DZY 200", -- dzy200 (catalogue)  vise-validate: ignore
    ["0x82626DC593D0A997"] = "DZY 80", -- dzy80 (binary)  vise-validate: ignore
    ["0xFDF0D712CD97F52C"] = "'95 Annis Hellion", -- hellion (catalogue)  vise-validate: ignore
    ["0x42DC813EB4C33611"] = "Canis Kamacho", -- kamacho (binary)  vise-validate: ignore
    ["0x218ED6596DF2B209"] = "Vapid Marshall", -- marshall (catalogue)  vise-validate: ignore
    ["0x047F7E807B407545"] = "Mer-Can Outlaw", -- outlaw (catalogue)  vise-validate: ignore
    ["0xFDC2384703533C75"] = "'86 Declasse Rancher", -- rancher (binary)  vise-validate: ignore
    ["0xE6D023B848F1A02C"] = "'84 Karin Rebel", -- rebel (binary)  vise-validate: ignore
    ["0x1798B68C10F9C5D6"] = "Vapid Riata", -- riata (binary)  vise-validate: ignore
    ["0xFD9FB6022CD2E727"] = "'70 Vapid Riata", -- riataclassic (catalogue)  vise-validate: ignore
    ["0x1064EA864C37F874"] = "Bravado Swamp Blaster", -- swamp (binary)  vise-validate: ignore
    ["0x4B82320CC5293143"] = "Dinka Verus", -- verus (catalogue)  vise-validate: ignore
    ["0x37BBC46694970469"] = "HVY Wastelander", -- wastelander (catalogue)  vise-validate: ignore
    ["0xEFBDE46D13A6E565"] = "Brute Boxville", -- boxville (catalogue)  vise-validate: ignore
    ["0x6D2E53BDC0867BE1"] = "'98 Declasse Burrito", -- burrito (catalogue)  vise-validate: ignore
    ["0x21D5061307A28EDC"] = "'78 Osprey Journey", -- journey (catalogue)  vise-validate: ignore
    ["0xF1F7FF01F23FE089"] = "Vapid Rumpo", -- rumpo (catalogue)  vise-validate: ignore
    ["0xFBE64412FD712CE6"] = "Vapid Speedo", -- speedo (catalogue)  vise-validate: ignore
    ["0x17CBD2686317A450"] = "Brute Taco Van", -- taco (catalogue)  vise-validate: ignore
    ["0x9694FFEC76339500"] = "'74 Bravado Youga", -- youga2 (catalogue)  vise-validate: ignore
    ["0x96E180FBD7265F71"] = "'79 Bravado Youga XL", -- yougaxl (catalogue)  vise-validate: ignore
    ["0x303FCE14BF767611"] = "Principe Alvino V1", -- alvinov1 (catalogue)  vise-validate: ignore
    ["0x0AF5430C4343839E"] = "Blade 500", -- blade500 (catalogue)  vise-validate: ignore
    ["0x0664E3ECEF2012C2"] = "'72 Western Cliffhanger", -- cliffhanger (catalogue)  vise-validate: ignore
    ["0xC63881012176A9D4"] = "'72 Dinka Enduro", -- enduro (catalogue)  vise-validate: ignore
    ["0x87B6C9B709DD0B2F"] = "Principe Esskey", -- esskey (catalogue)  vise-validate: ignore
    ["0xC7F646CD87F9A2F4"] = "Ubermacht FCR 1000", -- fcr (catalogue)  vise-validate: ignore
    ["0x3E6C5CF47EB6609D"] = "Principe Lectro", -- lectro (catalogue)  vise-validate: ignore
    ["0x502184DCCEADEC47"] = "Maibatsu Manchez", -- manchez (catalogue)  vise-validate: ignore
    ["0xA31EFFE428B7274C"] = "Western Nightblade", -- nightblade2 (catalogue)  vise-validate: ignore
    ["0xA4E829B7E368EF47"] = "Nagasaki Nimbe", -- nimbe (catalogue)  vise-validate: ignore
    ["0x036FE6FD0A3959A0"] = "Pulsebike", -- pulsebike (catalogue)  vise-validate: ignore
    ["0x074C429DDE950BC5"] = "Nagasaki SFB 1000", -- sfb1000 (catalogue)  vise-validate: ignore
    ["0x9E726DFFC8D22DEC"] = "Western Sovereign 107", -- sovereign107 (catalogue)  vise-validate: ignore
    ["0xABC6A0AF403D7B74"] = "Western Zombie Bobber", -- zombieb (catalogue)  vise-validate: ignore
    ["0x70D54E4D43616BCB"] = "Tuff BMX", -- bmx (catalogue)  vise-validate: ignore
    ["0xC90B5928E300DA7F"] = "Walter Cruiser", -- cruiser (catalogue)  vise-validate: ignore
    ["0x475005FA83394E3E"] = "Walter Crusher", -- crusher (catalogue)  vise-validate: ignore
    ["0x8EA8FC103C513F9A"] = "Shift-E FAN-E", -- eboost (binary)  vise-validate: ignore
    ["0x80E3E11FE143AFD4"] = "Del Perro Erode", -- erode (catalogue)  vise-validate: ignore
    ["0x51FE21298AB08763"] = "Walter Lombike", -- lombike (catalogue)  vise-validate: ignore
    ["0x3CBD42C50F146E14"] = "Boomazoom", -- mobilityscooter (binary)  vise-validate: ignore
    ["0xB8A9409BD69C586C"] = "Del Perro Scorcher", -- scorcher (catalogue)  vise-validate: ignore
    ["0xC6886898E7AAE4AF"] = "Endurex Aerobike", -- tribike (catalogue)  vise-validate: ignore
    ["0x7F6580222551992E"] = "Wheelchair", -- wheelchair (catalogue)  vise-validate: ignore
    ["0x10880FEC5B245C35"] = "Airgator Airboat 09", -- airgator (binary)  vise-validate: ignore
    ["0x56A1339AB42CC155"] = "Seashark Azure", -- azure (catalogue)  vise-validate: ignore
    ["0xC82C4ABAAC7897A2"] = "Bombora S23 CCS", -- bombora (catalogue)  vise-validate: ignore
    ["0x7929BE798B1D0469"] = "Calder CB69", -- calder (catalogue)  vise-validate: ignore
    ["0x785D0AEFE4DFABBB"] = "Decker Crake", -- crake (catalogue)  vise-validate: ignore
    ["0xEB823EA1DAEE0460"] = "Rugger Cretacean", -- cretacean (binary)  vise-validate: ignore
    ["0x253F459366E7DC59"] = "Calder Dibnah", -- dibnah (binary)  vise-validate: ignore
    ["0xCA0D7CD291657C2A"] = "Dingus Como", -- dinghy (catalogue)  vise-validate: ignore
    ["0xC5BD523449A93C6F"] = "Hulls Flatdeck", -- flatdeck (catalogue)  vise-validate: ignore
    ["0x14B868D41CBF2B96"] = "Rugger Fortune", -- fortune (binary)  vise-validate: ignore
    ["0x743D62FABE07D567"] = "Rugger Hemming", -- hemming (binary)  vise-validate: ignore
    ["0x3B2B126772B99471"] = "Inflatable Flamingo", -- inflatableflamingo (catalogue)  vise-validate: ignore
    ["0xB65A13C589DAA389"] = "Inflatable Towring", -- inflatabletowring (catalogue)  vise-validate: ignore
    ["0x71C465A140565342"] = "Jetmax", -- jetmax (binary)  vise-validate: ignore
    ["0x590417B30B283C70"] = "Crest Kayak", -- kayak (binary)  vise-validate: ignore
    ["0x4788466D317AC90C"] = "L35P", -- lurepredator (catalogue)  vise-validate: ignore
    ["0xBACEFD457E065833"] = "Calder Marquis", -- marquis (catalogue)  vise-validate: ignore
    ["0x32C29D59D28ACF7A"] = "Dingus Nepa", -- nepa (binary)  vise-validate: ignore
    ["0x786497C08FD081F8"] = "Hulls Pontoon", -- pontoon (binary)  vise-validate: ignore
    ["0x9B5FFA9D722EF2D7"] = "Rugger Rhode", -- rhode (catalogue)  vise-validate: ignore
    ["0x00408EADCA42BEF4"] = "Hulls Seacab", -- seacab (binary)  vise-validate: ignore
    ["0x1D607A69053F1E1D"] = "Sea Enchantress", -- seaenchantress (catalogue)  vise-validate: ignore
    ["0x22E9AE3CD4DC5EFF"] = "Hydroblast", -- seashark (catalogue)  vise-validate: ignore
    ["0x5C11A6E01395A464"] = "Seashark Sedna", -- sedna (catalogue)  vise-validate: ignore
    ["0x59428F74A4FF74E6"] = "Calder Shasa", -- shasa (catalogue)  vise-validate: ignore
    ["0xAF87F68524660D3C"] = "Lure Predator L20S", -- skivvy (catalogue)  vise-validate: ignore
    ["0xEED924E131E0F119"] = "Speeder 700 GT", -- speeder700gt (catalogue)  vise-validate: ignore
    ["0x1894B0C683E7E218"] = "Shitzu Squalo", -- squalo (catalogue)  vise-validate: ignore
    ["0x132AA45AE110FEDB"] = "Calder Torlan", -- torlan (catalogue)  vise-validate: ignore
    ["0x2D3AD15FD56BCBC0"] = "Voyager", -- voyager (catalogue)  vise-validate: ignore
    ["0x13BE53D008CE965F"] = "Calder Yakuruna", -- yakuruna (binary)  vise-validate: ignore
    ["0x1D2791CEE56C976B"] = "Annihilator", -- annihilator (binary)  vise-validate: ignore
    ["0x964E35F77D2E6F77"] = "Bottcher Buzzard", -- buzzard (binary)  vise-validate: ignore
    ["0x27169B29EB40B641"] = "Hauners Cargobob", -- cargobob (catalogue)  vise-validate: ignore
    ["0x7261F9EAA39B720E"] = "Buckingham Maverick", -- maverick (catalogue)  vise-validate: ignore
    ["0xA71A14DE62ABC578"] = "Nagasaki Sea Sparrow", -- seasparrow (catalogue)  vise-validate: ignore
    ["0x1B71D2901009EB57"] = "SuperVolito", -- supervolito (catalogue)  vise-validate: ignore
    ["0x82DB2B6C2C21A79A"] = "Buckingham Swift", -- swift (catalogue)  vise-validate: ignore
    ["0xD1AC77F0E14DBC67"] = "Buckingham Volatus", -- volatus (catalogue)  vise-validate: ignore
    ["0xA10BB1F7EDA7D841"] = "Streamer 216-C", -- 216cstreamer (binary)  vise-validate: ignore
    ["0x36D5B35F2DB4DECF"] = "Airmule", -- airmule (binary)  vise-validate: ignore
    ["0xAFBE251620DAF34D"] = "Mammoth Dodo", -- dodo (binary)  vise-validate: ignore
    ["0xA44599A225B944EE"] = "Bottcher Duster", -- duster (binary)  vise-validate: ignore
    ["0x01707A893E970344"] = "Lapwing 300-H", -- duster2 (catalogue)  vise-validate: ignore
    ["0x719E595BD68E4625"] = "Bottcher 020", -- jet (binary)  vise-validate: ignore
    ["0xC4B9356855245200"] = "Bottcher 015A", -- jet2 (binary)  vise-validate: ignore
    ["0xF9C61F0E90752BED"] = "Lapwing Mallard", -- mallard (catalogue)  vise-validate: ignore
    ["0x67A1CBFE0ADDFD54"] = "Lapwing Mammatus", -- mammatus (binary)  vise-validate: ignore
    ["0xE083106878133705"] = "Lapwing Nimbus", -- nimbus (binary)  vise-validate: ignore
    ["0xA12D0ADFB58E0BC1"] = "Buckingham Shamal", -- shamal (binary)  vise-validate: ignore
    ["0x3B0670BEA7102573"] = "Declasse Ambulance", -- ambulance (binary)  vise-validate: ignore
    ["0x4987C27AFC041E6D"] = "Interstate Ambulance", -- ambulance2 (catalogue)  vise-validate: ignore
    ["0x12AD0BECCB5DE87C"] = "Dingus Garda", -- coastguard (binary)  vise-validate: ignore
    ["0x9F174535F0776A5B"] = "MTL Pumper", -- firetruk2 (catalogue)  vise-validate: ignore
    ["0x58FC7079F9A30ABA"] = "Buckingham Police Maverick", -- polmav (catalogue)  vise-validate: ignore
    ["0x0BB9FDEFC4BDE3DB"] = "Brute Police Riot", -- riot (catalogue)  vise-validate: ignore
    ["0x3E44C05A19E2EBBD"] = "Hauners APC", -- apc (binary)  vise-validate: ignore
    ["0x813B4B530E463889"] = "Hauners Brigade", -- brigade (binary)  vise-validate: ignore
    ["0x6C0088BE0B1440A1"] = "Hauners P-996 LAZER", -- lazer (binary)  vise-validate: ignore
    ["0x833F7939ECB6A4E3"] = "Hauners Rhino Tank", -- rhino (binary)  vise-validate: ignore
    ["0x4F0A932DE35A0E73"] = "Hauners Ridgway", -- ridgway (catalogue)  vise-validate: ignore
    ["0x8BE72B3190F3264E"] = "Buckingham Valkyrie", -- valkyrie (catalogue)  vise-validate: ignore
    ["0xB1AABBE379E6C06B"] = "'97 Interstate Benson", -- benson (catalogue)  vise-validate: ignore
    ["0xDDEF8843112B2F92"] = "Cartright Biff", -- biff (catalogue)  vise-validate: ignore
    ["0xA2D98D0BFF75BABB"] = "Cartright Hauler", -- hauler (binary)  vise-validate: ignore
    ["0x449A8943A9DA8B26"] = "JoBuilt MB2-10", -- mb210 (binary)  vise-validate: ignore
    ["0x2E5F37F8732E594F"] = "Maibatsu Mule", -- mule (catalogue)  vise-validate: ignore
    ["0xD9DFB2A33DCC6CD0"] = "MTL Packer", -- packer (binary)  vise-validate: ignore
    ["0xEFA16C1FC306C197"] = "'81 JoBuilt Phantom Custom", -- phantom3 (binary)  vise-validate: ignore
    ["0xBD6121AD56729DC4"] = "'99 Interstate Stockade", -- stockade (binary)  vise-validate: ignore
    ["0xDB4399E43A1C19DE"] = "HVY Bulldozer", -- bulldozer (binary)  vise-validate: ignore
    ["0xF93024C990FA5BEE"] = "MTL CR5013", -- crane (binary)  vise-validate: ignore
    ["0xC5D7B9CD1CA9D5DE"] = "B3000 Excavator", -- digger (binary)  vise-validate: ignore
    ["0x14A504B2366C4081"] = "Dump", -- dump (binary)  vise-validate: ignore
    ["0x1E24E10BAA8F013A"] = "Lifta", -- forklift (binary)  vise-validate: ignore
    ["0xA8E5B3B75595F855"] = "JoBuilt Rubble", -- rubble (catalogue)  vise-validate: ignore
    ["0xE335F1738A073FEB"] = "TH42 Telehandler", -- telehandler (binary)  vise-validate: ignore
    ["0x81641535832FBD74"] = "Declasse D7700", -- tiptruck (catalogue)  vise-validate: ignore
    ["0xEEBAE6AD3830E800"] = "Whiffler Airport Bus", -- airbus (binary)  vise-validate: ignore
    ["0x684A6B97B6B0AC27"] = "Whiffler Bus", -- bus2 (binary)  vise-validate: ignore
    ["0x49BCB0CD2D5CEE43"] = "Whiffler Dashound", -- coach (binary)  vise-validate: ignore
    ["0x8FDCF2BD589C7CA0"] = "Brute Rental Bus", -- rentalbus (binary)  vise-validate: ignore
    ["0xC38702A78B32861B"] = "Vapid Shuttle", -- shuttle (catalogue)  vise-validate: ignore
    ["0xF5CCDB992CA0BFD0"] = "HVY Airtug", -- airtug (binary)  vise-validate: ignore
    ["0x7859CDC26928CE2D"] = "Maibatsu Caddy", -- caddy (binary)  vise-validate: ignore
    ["0xB961DE72C18EDF77"] = "'82 Maibatsu Caddy", -- caddy2 (catalogue)  vise-validate: ignore
    ["0xEF09B242B682B9A9"] = "Furrow TC 2350", -- furrowtc2350 (catalogue)  vise-validate: ignore
    ["0xB59FFDA014CF5C1A"] = "'32 Vapid Golfer", -- golfcarthotrod (catalogue)  vise-validate: ignore
    ["0xF3482F1C2BBA4F6F"] = "Mucker", -- muckspreader (catalogue)  vise-validate: ignore
    ["0x61E7A0A5901B7F5C"] = "Brute Ripley", -- ripley (catalogue)  vise-validate: ignore
    ["0x87B4C6DC5B0F23AE"] = "Sprayer", -- sprayer (binary)  vise-validate: ignore
    ["0x93081C85322F5E40"] = "Spreader", -- spreader (catalogue)  vise-validate: ignore
    ["0x3F0D910B190DB6FC"] = "'80 Interstate Yankee", -- towtruck (catalogue)  vise-validate: ignore
    ["0x384976E3228FB145"] = "'99 Jack Sheepe Fieldmaster", -- tractor2 (catalogue)  vise-validate: ignore
    ["0x36A5593334CF0B3A"] = "Bale Trailer", -- baletrailer (catalogue)  vise-validate: ignore
    ["0x1D8B67FC5923E749"] = "Freight Trailer", -- freighttrailer (binary)  vise-validate: ignore
    ["0xE629C6719A92536F"] = "Grain Trailer", -- graintrailer (catalogue)  vise-validate: ignore
    ["0x2E6077A8514A5F6C"] = "Quad Trailer", -- quadtrailer (catalogue)  vise-validate: ignore
    ["0x812159B63354BDF5"] = "Advert Trailer", -- traileradvert (catalogue)  vise-validate: ignore
    ["0x95419D130DB9CFC8"] = "Baggage Trailer", -- trailerbaggage1 (catalogue)  vise-validate: ignore
    ["0x5206C866C9A12887"] = "Baggage Trailer", -- trailerbaggage2 (catalogue)  vise-validate: ignore
    ["0xC6046E50D9AAB079"] = "Boat Trailer", -- trailerboats1 (catalogue)  vise-validate: ignore
    ["0xB237161F01B3A9AD"] = "Boat Trailer", -- trailerboats2 (catalogue)  vise-validate: ignore
    ["0x3D4C96A3B2BD14FE"] = "Boat Trailer", -- trailerboats3 (catalogue)  vise-validate: ignore
    ["0x5E5E5958D4AD69D2"] = "Boat Trailer", -- trailerboats4 (catalogue)  vise-validate: ignore
    ["0xE9C20F736C4ECA84"] = "Boat Trailer", -- trailerboats5 (catalogue)  vise-validate: ignore
    ["0x8AB3B730A31FA764"] = "Trailer", -- trailerbox (catalogue)  vise-validate: ignore
    ["0x1AE7FB9402B19C09"] = "Trailer", -- trailercar (catalogue)  vise-validate: ignore
    ["0xC7D11853C8F8DDBD"] = "Trailer", -- trailerfood (catalogue)  vise-validate: ignore
    ["0x4B07DB8965F39AB4"] = "Trailer", -- trailerfuel (catalogue)  vise-validate: ignore
    ["0x482842F930E9CB85"] = "Trailer", -- trailergenerator (catalogue)  vise-validate: ignore
    ["0x524EE43F28963650"] = "Gooseneck Trailer", -- trailergooseneck (binary)  vise-validate: ignore
    ["0xDB8CB92A4CBA3353"] = "Trailer", -- trailerjetfuel (catalogue)  vise-validate: ignore
    ["0x590D9A862B150F3B"] = "Trailer", -- trailerlivestock (catalogue)  vise-validate: ignore
    ["0xDDAEB6DEB3F0CBDA"] = "Trailer", -- trailermotorbike (catalogue)  vise-validate: ignore
    ["0xFE29572E616C25AD"] = "Trailers", -- trailers (binary)  vise-validate: ignore
    ["0x7D26ACDBD3BCB481"] = "Trailer", -- trailersmall (catalogue)  vise-validate: ignore
    ["0xFD51227D82ADB62F"] = "Trailer", -- trailersmoker (catalogue)  vise-validate: ignore
    ["0x8FFF5E427EB5B1CE"] = "Trailer", -- trailertip (catalogue)  vise-validate: ignore
    ["0x8970C692A0DAE75C"] = "Trailer", -- traileruld1 (binary)  vise-validate: ignore
    ["0x15A062E3FD993486"] = "Trailer", -- traileruld2 (catalogue)  vise-validate: ignore
    ["0x7B4E1D9F1CB85552"] = "Wyman Trailer", -- trailerwyman (catalogue)  vise-validate: ignore
    ["0x9C1EF98E53D915CF"] = "Freight '86", -- freight (catalogue)  vise-validate: ignore
    ["0x9D6CE81487AAFE39"] = "Freight Car", -- freightcar (catalogue)  vise-validate: ignore
    ["0x64784D26585B4C19"] = "Freight Grain", -- freightgrain (catalogue)  vise-validate: ignore
    ["0xFC6D3606FCE5C4B4"] = "Metromule", -- metromule (binary)  vise-validate: ignore
    ["0x0D9CA116D9C1B64A"] = "Metrotrain", -- metrotrain2 (binary)  vise-validate: ignore
    ["0xDDED95FD84DEC483"] = "Tanker", -- tankercar (catalogue)  vise-validate: ignore
    ["0xB93E52D4DD9036FF"] = "AML 205", -- train (binary)  vise-validate: ignore
    ["0x2B33B0680B745963"] = "AML C2", -- traincar2 (binary)  vise-validate: ignore
    ["0x04183F18C5BB63B7"] = "Whiffler Bus (Damaged)", -- bus2_dmg (binary)  vise-validate: ignore
    ["0x8B94586263CA99C1"] = "Whiffler Bus (Fragment)", -- bus2_frag (binary)  vise-validate: ignore
}
return {eligibility=eligibility, names=names}
