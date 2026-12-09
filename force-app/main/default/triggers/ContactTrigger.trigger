trigger ContactTrigger on Contact (
    before insert, before update,
    after insert, after update,
    after delete, after undelete
) {

    if (Trigger.isBefore || Trigger.isUndelete) {

        ContactDomain.validatePrimaryContact(Trigger.new);
    }

    if (Trigger.isAfter) {

        ContactEmailService.updatePrimaryEmail(
            Trigger.new, Trigger.old
        );

        ContactCountService.updateContactCount(
            Trigger.new, Trigger.old
        );
    }
}