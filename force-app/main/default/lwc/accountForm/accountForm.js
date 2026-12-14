import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin, CurrentPageReference } from 'lightning/navigation';
import { decodeDefaultFieldValues } from 'lightning/pageReferenceUtils';

export default class AccountForm extends NavigationMixin(LightningElement) {

    @api recordId;

    parentId;
hrContactId;

@wire(CurrentPageReference)
getPageReference(pageRef) {


    if (!this.recordId && pageRef?.state?.defaultFieldValues) {

        const defaults = decodeDefaultFieldValues(
            pageRef.state.defaultFieldValues
        );

        this.parentId = defaults.ParentId;
        this.hrContactId = defaults.HR_Contact__c;
    }
}

    handleSuccess(event) {

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: 'Account saved successfully',
                variant: 'success'
            })
        );

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: event.detail.id,
                objectApiName: 'Account',
                actionName: 'view'
            }
        });
    }
}