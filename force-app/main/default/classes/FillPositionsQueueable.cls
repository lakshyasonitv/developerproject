public with sharing class FillPositionsQueueable
    implements Queueable {

    private Set<Id> positionIds;

    public FillPositionsQueueable(Set<Id> positionIds) {
        this.positionIds = positionIds;
    }

    public void execute(QueueableContext context) {

        List<Position__c> positions = [
            SELECT Id, Status__c, Openings__c
            FROM Position__c
            WHERE Id IN :positionIds
            AND Openings__c = 0
            AND Status__c = 'Open'
            WITH USER_MODE
            FOR UPDATE
        ];

        for (Position__c position : positions) {
            position.Status__c = 'Filled';
        }

        if (!positions.isEmpty()) {
            update as user positions;
        }
    }
}