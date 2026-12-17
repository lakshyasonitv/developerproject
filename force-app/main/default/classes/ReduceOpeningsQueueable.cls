public with sharing class ReduceOpeningsQueueable
    implements Queueable {

    private Map<Id, Integer> hiringCounts;

    public ReduceOpeningsQueueable(Map<Id, Integer> hiringCounts) {
        this.hiringCounts = hiringCounts;
    }

    public void execute(QueueableContext context) {

        List<Position__c> positions = [
            SELECT Id, Openings__c, Status__c
            FROM Position__c
            WHERE Id IN :hiringCounts.keySet()
            AND Status__c = 'Open'
            WITH USER_MODE
            FOR UPDATE
        ];

        Set<Id> filledPositions = new Set<Id>();

        for (Position__c position : positions) {

            position.Openings__c = Math.max(
                0,
                position.Openings__c -
                hiringCounts.get(position.Id)
            );

            if (position.Openings__c == 0) {
                filledPositions.add(position.Id);
            }
        }

        if (!positions.isEmpty()) {
            update as user positions;
        }

        if (!filledPositions.isEmpty()) {
            System.enqueueJob(
                new FillPositionsQueueable(filledPositions)
            );
        }
    }
}