import unittest
import test_workflow as workflow

class ProfileTests(unittest.TestCase):
    setUp = workflow.WorkflowTests.setUp

    def test_profile_cancel_save_and_isolation(self):
        self.ns.OpenReport()
        g=self.lua.globals()
        f=g.ForeverContextWindow
        f.profile.scripts.OnClick()
        profile=g.ForeverContextProfileWindow
        profile.fields.format.scripts.OnClick()
        profile.cancel.scripts.OnClick()
        self.assertIsNone(self.ns.CharacterSettings().profile)
        f.profile.scripts.OnClick()
        for key in ('format','party','duration','duration','role'):
            profile.fields[key].scripts.OnClick()
        profile.save.scripts.OnClick()
        self.assertIn('Play style: Solo',f.report)
        self.assertIn('Session: 30 min',f.report)
        self.assertIn('Role: Tank',f.report)
        self.assertFalse(f.panel.shown)
        f.select.scripts.OnClick()
        self.assertTrue(f.text.selected)
        self.assertFalse(f.extraCheck.shown)
        self.lua.execute('ForeverContextCharacterDB=nil')
        self.assertIsNone(self.ns.CharacterSettings().profile)

    def test_quick_is_smaller_and_non_destructive(self):
        self.lua.execute('o=NS.CharacterSettings(); o.mode="talents"; o.modules={bags=true}; o.profile={}')
        o=self.ns.CharacterSettings()
        standard=self.ns.BuildExport()[0]
        o.profile.format='Quick'
        quick=self.ns.BuildExport()[0]
        self.assertLess(len(quick),len(standard))
        self.assertTrue(o.modules.bags)
        self.assertTrue(o.extended)
        self.assertNotIn('Equipment section:',quick)
        self.assertNotIn('FCPLAN/1',quick)
        self.assertIn('up to three',quick)
        o.mode='session'
        self.assertIn('FCPLAN/1',self.ns.BuildExport()[0])

    def test_full_respects_privacy_and_disabled_categories(self):
        self.lua.execute('o=NS.CharacterSettings(); o.extended=false; o.profile={format="Full"}; o.spoilerFree=true; o.modules={equipment=false,spells=false}')
        report=self.ns.BuildExport()[0]
        for token in ('PrivateName','Una misión','KNOWN SPELLS','EQUIPMENT AND ITEM DETAILS'):
            self.assertNotIn(token,report)
        self.assertIn('SKILLS AND PROFICIENCIES',report)
        self.assertFalse(self.ns.CharacterSettings().extended)

    def test_reply_language_and_invalid_saved_values(self):
        self.ns.SetLanguage('esES')
        self.assertIn('Reply in Español',self.ns.BuildExport()[0])
        self.lua.execute('NS.CharacterSettings().profile={reply="English",role="invalid role"}')
        report=self.ns.BuildExport()[0]
        self.assertIn('Reply in English',report)
        self.assertNotIn('invalid role',report)

    def test_draft_stops_loading(self):
        self.lua.execute('itemReady=false; NS.OpenReport(); f=ForeverContextWindow; f.goal.scripts.OnTextChanged(f,true)')
        f=self.lua.globals().ForeverContextWindow
        self.assertFalse(f.select.enabled)
        self.assertIsNone(f.scripts.OnUpdate)
        self.assertTrue(f.generate.enabled)

    def test_format_buttons_regenerate_and_keep_draft(self):
        self.ns.OpenReport()
        f=self.lua.globals().ForeverContextWindow
        f.goal.SetText(f.goal,'Quest with friends')
        f.formats.Quick.scripts.OnClick()
        self.assertIn('Quest with friends',f.report)
        self.assertIn('up to three',f.report)
        f.formats.Full.scripts.OnClick()
        self.assertIn('KNOWN SPELLS',f.report)
        f.formats.Standard.scripts.OnClick()
        self.assertFalse(f.extraCheck.shown)
        f.disclosure.scripts.OnClick()
        self.assertTrue(f.extraCheck.shown)
        self.assertNotIn('up to three',f.report)

    def test_header_and_active_controls(self):
        self.ns.OpenReport('talents')
        f=self.lua.globals().ForeverContextWindow
        self.assertIn('Guerrero',f.subtitle.value)
        self.assertIn('49%',f.xp.value)
        self.assertAlmostEqual(f.fill.width,236*12345/25000)
        self.assertTrue(f.modes.talents.fcActive)
        self.assertFalse(f.modes.overview.fcActive)
        self.assertIn('Dusk',f.art.texture)
        self.assertEqual(f.formats.Quick.template,'BackdropTemplate')
        f.formats.Quick.scripts.OnClick()
        self.assertTrue(f.formats.Quick.fcActive)
        self.assertFalse(f.formats.Standard.fcActive)

    def test_hidden_xp_and_localized_question(self):
        self.lua.execute('UnitXPMax=function() return 0 end; NS.SetLanguage("esES"); NS.OpenReport("gear")')
        f=self.lua.globals().ForeverContextWindow
        self.assertFalse(f.track.shown)
        self.assertEqual(f.question.value,'¿Qué equipo mejoro primero?')
        self.lua.execute('UnitXPMax=nil; NS.OpenReport("review")')
        self.assertFalse(f.track.shown)
        self.assertEqual(f.question.value,'¿Cómo va mi plan?')

    def test_tab_refreshes_edited_goal_and_selection_marker(self):
        self.ns.OpenReport('gear')
        f=self.lua.globals().ForeverContextWindow
        self.assertTrue(f.modes.gear.marker.shown)
        self.assertFalse(f.modes.review.marker.shown)
        f.text.scripts.OnTabPressed()
        self.assertTrue(f.goal.focus)
        f.goal.SetText(f.goal,'New goal')
        f.goal.scripts.OnTextChanged(f.goal,True)
        self.assertFalse(f.select.enabled)
        f.goal.scripts.OnTabPressed()
        self.assertIn('New goal',f.report)
        self.assertTrue(f.text.focus)
        f.formats.Quick.scripts.OnClick()
        self.assertTrue(f.formats.Quick.marker.shown)
        self.assertFalse(f.formats.Standard.marker.shown)

    def test_profile_navigation_both_directions(self):
        self.lua.globals().SlashCmdList.FOREVER_CONTEXT('profile')
        f=self.lua.globals().ForeverContextProfileWindow
        f.previous.role.scripts.OnClick()
        self.assertEqual(f.draft.profile.role,'DPS')
        f.nextChoice.role.scripts.OnClick()
        self.assertEqual(f.draft.profile.role,'Any')
        f.cancel.scripts.OnClick()
        self.assertIsNone(self.ns.CharacterSettings().profile)

    def test_comparison_summary_is_localized_and_compact(self):
        self.ns.SetLanguage('esES')
        self.lua.execute("""
            local db=NS.CharacterSettings()
            db.profile={format='Quick',party='Solo',role='DPS',duration='30 min'}
            NS.CharacterState().candidates={A='item:1264',B='item:456'}
            local previous=C_Item.GetItemInfo
            C_Item.GetItemInfo=function(q)
                if q=='item:1264' then return 'Azota cabezas',q,3,29 end
                if q=='item:456' then return 'Segundo objeto',q,2,30 end
                return previous(q)
            end
        """)
        self.ns.OpenReport('compare')
        f=self.lua.globals().ForeverContextWindow
        self.assertIn('Azota cabezas',f.description.value)
        self.assertIn('Segundo objeto',f.description.value)
        self.assertIn('Español',f.summary.value)
        self.assertIn('DPS',f.summary.value)
        self.assertNotIn('Reply in',f.summary.value)
        self.assertNotIn('Player preferences',f.summary.value)
        self.assertIn('Reply in Español',f.report)
        self.assertTrue(f.editItems.shown)
        self.assertEqual(f.height,524)
        self.assertIn('Ver informe',f.disclosure.value)
        f.disclosure.scripts.OnClick()
        self.assertIn('Ocultar informe',f.disclosure.value)
        self.assertEqual(f.height,812)
        self.assertFalse(f.text.focus)
        f.disclosure.scripts.OnClick()
        self.assertFalse(f.panel.shown)
        f.select.scripts.OnClick()
        self.assertTrue(f.panel.shown)
        self.assertTrue(f.text.selected)
        self.ns.OpenReport('overview')
        self.assertFalse(f.editItems.shown)
        self.assertFalse(f.panel.shown)

    def test_disclosure_preserves_warnings_and_privacy(self):
        self.lua.execute('itemReady=false; NS.CharacterSettings().includeName=true; NS.OpenReport(); for i=1,10 do tick(0.5) end')
        f=self.lua.globals().ForeverContextWindow
        self.assertIn('Include character name',f.disclosure.value)
        self.assertIn('pending data',f.status.value)
        f.disclosure.scripts.OnClick()
        f.disclosure.scripts.OnClick()
        self.assertIn('pending data',f.status.value)
        f.goal.scripts.OnTextChanged(f.goal,True)
        self.assertFalse(f.disclosure.enabled)
        self.assertFalse(f.select.enabled)

    def test_fold_hides_scroll_frame_and_restores_it_for_copy(self):
        self.ns.OpenReport('compare')
        f=self.lua.globals().ForeverContextWindow
        self.assertFalse(f.scroll.IsVisible(f.scroll))
        self.assertFalse(f.text.IsVisible(f.text))
        f.disclosure.scripts.OnClick()
        self.assertTrue(f.scroll.IsVisible(f.scroll))
        f.disclosure.scripts.OnClick()
        self.assertFalse(f.scroll.IsVisible(f.scroll))
        f.select.scripts.OnClick()
        self.assertTrue(f.text.IsVisible(f.text))
        self.assertTrue(f.text.selected)

    def test_spanish_comparison_and_action_contrast(self):
        self.ns.SetLanguage('esES')
        self.ns.OpenReport('compare')
        f=self.lua.globals().ForeverContextWindow
        self.assertEqual(f.summary.value,'Respuesta de la IA · Español')
        self.assertEqual(f.editItems.value,'Cambiar objetos')
        self.assertRegex(f.disclosure.value,r'\d+,\d kB')
        label=f.select.GetFontString(f.select)
        self.assertEqual(label.shadowAlpha,0)
        self.assertEqual(label.shadow[1],0)
        f.select.Disable(f.select)
        self.assertGreater(label.ink[1],0.5)
        f.select.Enable(f.select)
        self.assertLess(label.ink[1],0.2)
