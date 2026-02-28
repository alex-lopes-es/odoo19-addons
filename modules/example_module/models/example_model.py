# -*- coding: utf-8 -*-
# Part of odoo19-addons. See LICENSE file for full copyright and licensing details.

from odoo import api, fields, models
from odoo.exceptions import ValidationError


class ExampleModel(models.Model):
    """
    A minimal example model demonstrating common Odoo 19 field types,
    computed fields, constraints, and basic business logic.

    This serves as a reference for the odoo19-addons development scaffold.
    """

    _name = 'example.model'
    _description = 'Example Model'
    _order = 'name asc'

    # -------------------------------------------------------------------------
    # Fields
    # -------------------------------------------------------------------------

    name = fields.Char(
        string='Name',
        required=True,
        index=True,
        help='The display name of this record.',
    )
    description = fields.Text(
        string='Description',
        help='An optional long-form description.',
    )
    active = fields.Boolean(
        string='Active',
        default=True,
        help='Uncheck to archive this record.',
    )
    state = fields.Selection(
        selection=[
            ('draft', 'Draft'),
            ('confirmed', 'Confirmed'),
            ('cancelled', 'Cancelled'),
        ],
        string='State',
        default='draft',
        required=True,
        copy=False,
        index=True,
    )
    priority = fields.Integer(
        string='Priority',
        default=0,
        help='Higher values indicate higher priority.',
    )
    score = fields.Float(
        string='Score',
        digits=(10, 2),
        default=0.0,
        help='A numeric score between 0.0 and 100.0.',
    )
    # Computed field: full label combining name + state
    label = fields.Char(
        string='Label',
        compute='_compute_label',
        store=True,
        help='Auto-computed display label.',
    )
    # Date / DateTime
    start_date = fields.Date(
        string='Start Date',
    )
    created_at = fields.Datetime(
        string='Created At',
        readonly=True,
        default=fields.Datetime.now,
    )

    # -------------------------------------------------------------------------
    # Computed Fields
    # -------------------------------------------------------------------------

    @api.depends('name', 'state')
    def _compute_label(self):
        """Compute a display label combining name and state."""
        for record in self:
            if record.name:
                state_label = dict(self._fields['state'].selection).get(record.state, '')
                record.label = f"{record.name} [{state_label}]"
            else:
                record.label = ''

    # -------------------------------------------------------------------------
    # Constraints
    # -------------------------------------------------------------------------

    @api.constrains('score')
    def _check_score(self):
        """Ensure score is within valid range."""
        for record in self:
            if not (0.0 <= record.score <= 100.0):
                raise ValidationError(
                    f"Score must be between 0.0 and 100.0. Got: {record.score}"
                )

    @api.constrains('name')
    def _check_name_not_empty(self):
        """Ensure name is not just whitespace."""
        for record in self:
            if record.name and not record.name.strip():
                raise ValidationError("Name cannot be blank or whitespace only.")

    # -------------------------------------------------------------------------
    # Business Logic
    # -------------------------------------------------------------------------

    def action_confirm(self):
        """Transition record(s) to 'confirmed' state."""
        for record in self:
            if record.state != 'draft':
                raise ValidationError(
                    f"Only draft records can be confirmed. '{record.name}' is '{record.state}'."
                )
            record.state = 'confirmed'
        return True

    def action_cancel(self):
        """Transition record(s) to 'cancelled' state."""
        for record in self:
            if record.state == 'cancelled':
                continue
            record.state = 'cancelled'
        return True

    def action_reset_to_draft(self):
        """Reset cancelled records back to draft."""
        for record in self:
            if record.state != 'cancelled':
                raise ValidationError(
                    f"Only cancelled records can be reset to draft. '{record.name}' is '{record.state}'."
                )
            record.state = 'draft'
        return True

    # -------------------------------------------------------------------------
    # Name Search Override
    # -------------------------------------------------------------------------

    @api.model
    def _name_search(self, name='', domain=None, operator='ilike', limit=100, order=None):
        """Allow searching by name or description."""
        domain = domain or []
        if name:
            domain = [('name', operator, name)] + domain
        return self._search(domain, limit=limit, order=order)
