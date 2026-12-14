import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';

export default class ConsultantForm extends NavigationMixin(LightningElement) {

    @api recordId;

    handleSuccess(event) {

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: 'Consultant saved successfully',
                variant: 'success'
            })
        );

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: event.detail.id,
                objectApiName: 'Consultant__c',
                actionName: 'view'
            }
        });
    }
}