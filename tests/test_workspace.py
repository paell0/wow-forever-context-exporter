"""Regression cases for the in-game 1.6 workspace."""
import unittest
import test_community as community


class WorkspaceTests(unittest.TestCase):
    setUp = community.CommunityTests.setUp
    bags_ready = community.CommunityTests.bags_ready
    profile = community.CommunityTests.profile

    def test_sidebar_switching_without_intermediate_hub(self):
        self.ns.OpenReport()
        g = self.lua.globals()
        root = g.ForeverContextWorkspace
        self.assertEqual(root.active, 'Home')
        self.assertEqual(len(list(root.links.keys())), 8)
        for key in ('Plan','Bags','Keep','Sources','Loadouts','Comparison','Options','Home'):
            old = root.current
            root.links[key].scripts.OnClick()
            self.assertTrue(root.shown)
            self.assertFalse(old.shown)
            self.assertTrue(root.current.shown)
            self.assertEqual(root.active, key)
            self.assertTrue(root.links[key].fcActive)
            self.assertIsNone(g.ForeverContextToolsWindow)
        self.lua.execute('combat=true;dispatch("PLAYER_REGEN_DISABLED")')
        self.assertFalse(root.shown)

    def test_inventory_grid_search_and_category_filters(self):
        self.bags_ready()
        self.lua.execute("bagItems[5]={itemID=500,itemName='Food',iconFileID=987};local old=C_Item.GetItemInfo; C_Item.GetItemInfo=function(q) if q=='item:500' then return 'Food',q,1,1,1,'Consumable','Food',1,'',nil,2,0 end return old(q) end")
        self.ns.OpenBagWindow()
        f = self.lua.globals().ForeverContextBagsWindow
        self.assertEqual(f.tiles[2].count.value,'10')
        self.assertEqual(f.tiles[1].qualityHex,'1eff00')
        self.assertEqual(f.tiles[5].icon.texture,987)
        f.filters[3].scripts.OnClick()
        self.assertEqual(f.rows[1].name,'Food')
        f.filters[4].scripts.OnClick()
        self.assertEqual(f.rows[1].name,'Ore')
        f.filters[1].scripts.OnClick()
        f.search.SetText(f.search,'sWoRd')
        self.assertEqual(len(f.rows),2)
        f.search.SetText(f.search,'missing')
        self.assertFalse(f.keep.enabled)
        self.assertFalse(f.tiles[1].shown)
        self.assertFalse(self.ns.ModuleEnabled(self.ns.CharacterSettings(),'bags'))

    def test_grid_pages_keep_exact_variant(self):
        self.bags_ready()
        self.lua.execute('for i=5,49 do bagItems[i]=bagItems[4] end')
        self.ns.OpenBagWindow()
        f=self.lua.globals().ForeverContextBagsWindow
        self.assertTrue(f.tiles[48].shown)
        f.next.scripts.OnClick()
        self.assertEqual(f.tiles[1].index,49)
        self.assertFalse(f.tiles[2].shown)
        f.tiles[1].scripts.OnClick()
        f.a.scripts.OnClick()
        self.assertIn('item:100:8:',self.ns.CharacterState().candidates.A)
        self.assertEqual(f.tiles[1].badge.value,'A')
        f.previous.scripts.OnClick()
        self.assertEqual(f.tiles[1].index,1)

    def test_protection_7746_saved_and_removed_in_spanish(self):
        self.ns.SetLanguage('esES')
        self.ns.OpenKeepWindow()
        f=self.lua.globals().ForeverContextKeepWindow
        f.item.SetText(f.item,'item:7746:::::::34:1489::11::::::')
        f.reason.SetText(f.reason,'Para mi chamán')
        f.save.scripts.OnClick()
        self.assertIn('1/100',f.pages.value)
        self.assertTrue(f.rows[1].tile.shown)
        self.assertEqual(f.rows[1].id,7746)
        self.ns.OpenBagWindow()
        self.ns.OpenKeepWindow()
        self.assertIn('Para mi chamán',f.rows[1].text.value)
        f.rows[1].remove.scripts.OnClick()
        self.assertIn('0/100',f.pages.value)
        self.assertEqual(f.status.value,'')
        self.assertTrue(f.empty.shown)
        self.assertFalse(f.rows[1].tile.shown)

    def test_plan_editor_preview_accept_progress_and_reopen(self):
        self.ns.SetLanguage('esES')
        self.ns.OpenPlanWindow()
        f=self.lua.globals().ForeverContextPlanWindow
        self.assertIsNone(f.input.template)
        f.example.scripts.OnClick()
        self.assertTrue(f.accept.enabled)
        self.assertIn('Subir un nivel',f.rows[1].text.value)
        self.assertIsNone(self.ns.CharacterState().plan)
        f.accept.scripts.OnClick()
        self.assertFalse(f.scroll.shown)
        check=f.rows[2].check
        check.SetChecked(check,True)
        check.scripts.OnClick(check)
        self.assertAlmostEqual(f.fill.width,356)
        f.toggle.scripts.OnClick()
        self.assertTrue(f.scroll.shown)
        self.assertTrue(f.input.focus)

    def test_source_search_and_page_selection(self):
        for i in range(12):
            self.ns.SaveItemSource(str(100+i),'Vendor',f'Vendor {i}','','')
        self.ns.OpenSourcesWindow()
        f=self.lua.globals().ForeverContextSourcesWindow
        f.next.scripts.OnClick()
        self.assertEqual(f.index,6)
        f.list[3].scripts.OnClick()
        self.assertIn('Vendor 7',f.text.value)
        f.search.SetText(f.search,'Vendor 11')
        self.assertEqual(len(f.records),1)
        self.assertIn('Vendor 11',f.text.value)
        self.assertFalse(f.next.enabled)
        f.search.SetText(f.search,'zzz')
        self.assertFalse(f.remove.enabled)

    def test_talent_grid_code_is_optional(self):
        self.ns.SaveTalentProfile(self.profile())
        self.ns.OpenLoadoutsWindow()
        f=self.lua.globals().ForeverContextLoadoutsWindow
        self.assertFalse(f.scroll.shown)
        self.assertIn('Deadmines',f.profiles[1].value)
        f.profiles[1].scripts.OnClick()
        f.copy.scripts.OnClick()
        self.assertTrue(f.scroll.shown)
        self.assertTrue(f.text.selected)
        f.toggle.scripts.OnClick()
        self.assertFalse(f.scroll.shown)
        self.assertTrue(f.profiles[1].shown)

    def test_stat_delta_and_missing_data(self):
        self.bags_ready()
        self.ns.SetCandidate('A','100')
        self.ns.SetCandidate('B','200')
        self.lua.execute("C_Item.GetItemStats=function(q) if q=='item:100' then return {Strength=4,Armor=5} else return {Strength=7} end end")
        self.ns.OpenComparisonWindow()
        f=self.lua.globals().ForeverContextComparisonWindow
        self.assertIn('+3.00',f.stats.value)
        self.assertIn('B ?',f.stats.value)
        self.assertNotIn('-5.00',f.stats.value)
        self.assertTrue(f.icons.A.shown)
        f.clear.scripts.OnClick()
        self.assertFalse(f.icons.A.shown)
        self.assertEqual(f.stats.value,'')
