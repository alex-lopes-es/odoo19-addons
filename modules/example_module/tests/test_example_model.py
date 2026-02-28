# -*- coding: utf-8 -*-
# Part of odoo19-addons. See LICENSE file for full copyright and licensing details.

"""
Tests for example.model in the example_module.

Odoo 19 testing notes:
- Use TransactionCase (NOT SavepointCase, which is deprecated in 19.0)
- Each test method gets a full transaction that is rolled back at the end.
- Use self.env to access the Odoo ORM environment.
- Access records via self.env['model.name'].
"""

from odoo.tests.common import TransactionCase
from odoo.exceptions import ValidationError


class TestExampleModel(TransactionCase):
    """Test suite for example.model."""

    def setUp(self):
        """Set up common test fixtures before each test method runs."""
        super().setUp()
        # Create a base record to use across tests
        self.record = self.env['example.model'].create({
            'name': 'Test Record',
            'description': 'A test record for unit tests',
            'score': 75.0,
            'state': 'draft',
        })

    # -------------------------------------------------------------------------
    # Creation Tests
    # -------------------------------------------------------------------------

    def test_create_basic_record(self):
        """A record with minimal required fields can be created."""
        record = self.env['example.model'].create({'name': 'Minimal Record'})
        self.assertTrue(record.id, "Record should have been created with a valid ID")
        self.assertEqual(record.name, 'Minimal Record')
        self.assertEqual(record.state, 'draft', "Default state should be 'draft'")
        self.assertEqual(record.score, 0.0, "Default score should be 0.0")
        self.assertTrue(record.active, "New records should be active by default")

    def test_create_sets_created_at(self):
        """created_at should be populated automatically on creation."""
        record = self.env['example.model'].create({'name': 'Timestamped'})
        self.assertIsNotNone(record.created_at, "created_at should be set on creation")

    def test_create_multiple_records(self):
        """Multiple records can be created independently."""
        names = ['Alpha', 'Beta', 'Gamma']
        records = self.env['example.model'].create([{'name': n} for n in names])
        self.assertEqual(len(records), 3, "Should have created 3 records")
        created_names = records.mapped('name')
        for name in names:
            self.assertIn(name, created_names)

    # -------------------------------------------------------------------------
    # Computed Field Tests
    # -------------------------------------------------------------------------

    def test_label_computed_on_create(self):
        """The 'label' field is computed from name + state."""
        record = self.env['example.model'].create({
            'name': 'My Widget',
            'state': 'draft',
        })
        self.assertEqual(record.label, 'My Widget [Draft]')

    def test_label_updates_on_state_change(self):
        """The 'label' field recomputes when state changes."""
        self.record.action_confirm()
        self.assertEqual(self.record.label, 'Test Record [Confirmed]')

    def test_label_updates_on_name_change(self):
        """The 'label' field recomputes when name changes."""
        self.record.name = 'Updated Name'
        self.assertEqual(self.record.label, 'Updated Name [Draft]')

    # -------------------------------------------------------------------------
    # Constraint Tests
    # -------------------------------------------------------------------------

    def test_score_must_be_within_range_valid(self):
        """Score values 0.0 to 100.0 are accepted."""
        for score in [0.0, 50.0, 99.99, 100.0]:
            # Should not raise
            self.record.score = score
            self.record._check_score()

    def test_score_below_zero_raises(self):
        """Score below 0.0 should raise a ValidationError."""
        with self.assertRaises(ValidationError):
            self.env['example.model'].create({
                'name': 'Invalid Score',
                'score': -1.0,
            })

    def test_score_above_100_raises(self):
        """Score above 100.0 should raise a ValidationError."""
        with self.assertRaises(ValidationError):
            self.env['example.model'].create({
                'name': 'Invalid Score',
                'score': 100.01,
            })

    # -------------------------------------------------------------------------
    # State Transition Tests
    # -------------------------------------------------------------------------

    def test_action_confirm_from_draft(self):
        """A draft record can be confirmed."""
        self.assertEqual(self.record.state, 'draft')
        result = self.record.action_confirm()
        self.assertEqual(self.record.state, 'confirmed')
        self.assertTrue(result, "action_confirm should return True")

    def test_action_confirm_already_confirmed_raises(self):
        """Confirming an already-confirmed record raises ValidationError."""
        self.record.action_confirm()
        with self.assertRaises(ValidationError):
            self.record.action_confirm()

    def test_action_cancel_from_draft(self):
        """A draft record can be cancelled."""
        self.record.action_cancel()
        self.assertEqual(self.record.state, 'cancelled')

    def test_action_cancel_from_confirmed(self):
        """A confirmed record can be cancelled."""
        self.record.action_confirm()
        self.record.action_cancel()
        self.assertEqual(self.record.state, 'cancelled')

    def test_action_cancel_idempotent(self):
        """Cancelling an already-cancelled record does not raise."""
        self.record.action_cancel()
        # Should not raise
        self.record.action_cancel()
        self.assertEqual(self.record.state, 'cancelled')

    def test_action_reset_to_draft_from_cancelled(self):
        """A cancelled record can be reset to draft."""
        self.record.action_cancel()
        self.record.action_reset_to_draft()
        self.assertEqual(self.record.state, 'draft')

    def test_action_reset_to_draft_from_confirmed_raises(self):
        """Resetting a confirmed (non-cancelled) record raises ValidationError."""
        self.record.action_confirm()
        with self.assertRaises(ValidationError):
            self.record.action_reset_to_draft()

    # -------------------------------------------------------------------------
    # Search & Read Tests
    # -------------------------------------------------------------------------

    def test_search_by_name(self):
        """Records can be found by name search."""
        self.env['example.model'].create({'name': 'SearchableItem'})
        results = self.env['example.model'].search([('name', '=', 'SearchableItem')])
        self.assertTrue(len(results) >= 1, "Should find at least one record")

    def test_active_filter(self):
        """Archived (active=False) records are excluded from default searches."""
        archived = self.env['example.model'].create({
            'name': 'Archived Record',
            'active': False,
        })
        results = self.env['example.model'].search([('name', '=', 'Archived Record')])
        self.assertNotIn(archived, results, "Archived records should not appear in default search")

    def test_read_fields(self):
        """Record fields can be read back correctly."""
        record = self.env['example.model'].create({
            'name': 'Readable',
            'description': 'Some description',
            'score': 42.5,
            'priority': 3,
        })
        data = record.read(['name', 'description', 'score', 'priority'])[0]
        self.assertEqual(data['name'], 'Readable')
        self.assertEqual(data['description'], 'Some description')
        self.assertAlmostEqual(data['score'], 42.5)
        self.assertEqual(data['priority'], 3)

    # -------------------------------------------------------------------------
    # Batch Operations
    # -------------------------------------------------------------------------

    def test_confirm_multiple_records(self):
        """action_confirm can be called on a recordset of multiple draft records."""
        records = self.env['example.model'].create([
            {'name': 'Batch A'},
            {'name': 'Batch B'},
            {'name': 'Batch C'},
        ])
        records.action_confirm()
        for rec in records:
            self.assertEqual(rec.state, 'confirmed',
                             f"Record '{rec.name}' should be confirmed")

    def test_cancel_multiple_records(self):
        """action_cancel can be called on a mixed-state recordset."""
        r1 = self.env['example.model'].create({'name': 'Cancel A'})
        r2 = self.env['example.model'].create({'name': 'Cancel B'})
        r2.action_confirm()
        all_records = r1 | r2
        all_records.action_cancel()
        self.assertEqual(r1.state, 'cancelled')
        self.assertEqual(r2.state, 'cancelled')
