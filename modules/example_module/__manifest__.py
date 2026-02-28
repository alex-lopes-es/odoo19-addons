# -*- coding: utf-8 -*-
# Part of odoo19-addons. See LICENSE file for full copyright and licensing details.

{
    'name': 'Example Module',
    'version': '19.0.1.0.0',
    'summary': 'A minimal working example module for Odoo 19',
    'description': """
Example Module
==============
This module serves as a reference implementation and smoke-test for the
odoo19-addons development environment. It demonstrates:

- The correct Odoo 19 module structure
- A simple model with fields
- Proper test patterns using TransactionCase
- The manifest format required for Odoo 19

Use this as a template when creating new modules with:
    make scaffold MODULE=my_module_name
    """,
    'author': 'alex',
    'website': '',
    'license': 'LGPL-3',
    'category': 'Uncategorized',
    'depends': ['base'],
    'data': [
        'security/ir.model.access.csv',
        'views/example_model_views.xml',
    ],
    'demo': [],
    'installable': True,
    'auto_install': False,
    'application': False,
}
