global with sharing class AchievementFieldSetPicklist
    extends VisualEditor.DynamicPickList {

    global override VisualEditor.DataRow getDefaultValue() {
        return new VisualEditor.DataRow(
            'Achievement Header', 'Achievement_Header'
        );
    }

    global override VisualEditor.DynamicPickListRows getValues() {

        VisualEditor.DynamicPickListRows options =
            new VisualEditor.DynamicPickListRows();

        options.addRow(new VisualEditor.DataRow('None', 'NONE'));

        addFieldSets(options, Achievement__c.SObjectType);
        addFieldSets(options, Review_Feedback__c.SObjectType);

        return options;
    }

    private void addFieldSets(
        VisualEditor.DynamicPickListRows options,
        Schema.SObjectType objectType
    ) {

        Map<String, Schema.FieldSet> fieldSets =
            objectType.getDescribe().fieldSets.getMap();

        for (Schema.FieldSet fieldSet : fieldSets.values()) {

            options.addRow(new VisualEditor.DataRow(
                fieldSet.getLabel(),
                fieldSet.getName()
            ));
        }
    }
}