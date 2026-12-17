global with sharing class ConsultantFieldSetPicklist
    extends VisualEditor.DynamicPickList {

    global override VisualEditor.DataRow getDefaultValue() {

        return new VisualEditor.DataRow(
            'Consultant Summary',
            'Consultant_Summary'
        );
    }

    global override VisualEditor.DynamicPickListRows getValues() {

        VisualEditor.DynamicPickListRows options =
            new VisualEditor.DynamicPickListRows();

        Map<String, Schema.FieldSet> fieldSets =
            Consultant__c.SObjectType.getDescribe()
                .fieldSets.getMap();

        for (Schema.FieldSet fieldSet : fieldSets.values()) {

            options.addRow(
                new VisualEditor.DataRow(
                    fieldSet.getLabel(),
                    fieldSet.getName()
                )
            );
        }

        return options;
    }
}