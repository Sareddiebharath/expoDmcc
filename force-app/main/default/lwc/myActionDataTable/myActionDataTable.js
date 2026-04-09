import { LightningElement,api,track,wire } from 'lwc';
import getData from '@salesforce/apex/MyActionsDataTableController.getMyWorkDataTableRecords';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex'; 
export default class MyActionDataTable extends NavigationMixin(LightningElement) {
    @api objectName='';     
    @api fieldSetName='';  
    @api tableLabel;
    @api rowSize=5;
    @api columnHeader;
    @api rowLabel;
    @api isMyActionsPage = false;
    @api myActionsRedirectUrl;
    @api isRequestPage = false;
    @track columns = [];
    @track data = [];
    sortedBy ='';
    sortedDirection = 'desc';
    offsetSize = 0;
    isLoading = false;
    enableInfinite = false;
    viewAll =false;
    isInitialLoading = true;
    hasData=true;
    actionResult;


    connectedCallback() {
        if (!this.isMyActionsPage) {
            this.enableInfinite = true;
            this.viewAll = true;
        }

        if (this.actionResult) {
            refreshApex(this.actionResult);
        }

}

    @wire(getData, {
        objectName: '$objectName',
        fieldSetName: '$fieldSetName',
        filtervalue: 'none',
        sortBy : '$sortedBy',
        sortDirection : '$sortedDirection' ,
        rowSize :'$rowSize',
        offsetSize: '$offsetSize',
        isRequestPage: '$isRequestPage'
    })

    wiredData(result) {        
        this.actionResult = result;   
        const { data, error } = result;

        if (data) {
            console.log('data', data);
            console.log('data.columns', data.columns);
            console.log('data.records', data.records);
            let fieldSetColumns = data.columns.map(col => {
                if (col.fieldName === 'Portal_Service_Request_Name__c') {
                    return {
                        label: 'Service Request Type',
                        fieldName: col.fieldName,
                        type: 'text',
                        sortable: true
                    };
                }

        

        return {
            label: col.label,
            fieldName: col.fieldName,
            type: col.type === 'datetime' ? 'date' : col.type,
            sortable: true
        };
    });
            
                fieldSetColumns.push({
                label: this.columnHeader,
                type: 'button-icon',
                fixedWidth: 80,
                typeAttributes: {
                    iconName: 'utility:preview', 
                    name: 'viewRecord',
                    title: 'View',
                    variant: 'border-filled',
                    alternativeText: 'View'
                }
            });
           

            this.columns = [...fieldSetColumns];
            if (this.offsetSize === 0) {
            this.data = data.records;
            } else {
                this.data = [...this.data, ...data.records];
            }

            if(this.data.length === 0){
                this.hasData = false;
            }

            this.isLoading = false;
            this.isInitialLoading = false;
            if (data.records.length < Number(this.rowSize)) {
            this.enableInfinite = false;
}

        } else if (error) {
            console.error('Actions Error'+JSON.stringify(error));
            this.isInitialLoading = false;
        }
    }


  

    handleRowAction(event) {
         const actionName = event.detail.action.name;
         const row = event.detail.row;
         console.log('row',row);

        if (actionName === 'viewRecord') {
            const recordId = this.isRequestPage ? row.Id : row.recordId;
            if (this.isRequestPage && row.finalizeAmendmentFlg__c && row.External_Status_Name__c == 'Draft') {

            this[NavigationMixin.Navigate]({
                type: 'comm__namedPage',
                attributes: {
                    name: 'Document_Upload__c'
                },
                state: {
                    id: recordId
                }
            });

        }else if(this.isRequestPage &&  row.External_Status_Name__c == 'Draft'){
             this[NavigationMixin.Navigate]({
                                    type: 'comm__namedPage',
                                    attributes: {
                                        name: 'SR_Creation__c'
                                    },
                                    state: {
                                        'id': recordId,
                                        'RecordTypeName': row.Record_Type_Name__c, 
                                        'RecordType': row.RecordTypeId
                                    }
                                });

        } else {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: recordId,
                    objectApiName: 'Service_Request__c',
                    actionName: 'view'
                }
            });

        }
    }

} 

    handleSort(event) {
        const { fieldName, sortDirection } = event.detail;
        this.sortedBy = fieldName;
        this.sortedDirection = sortDirection;
        this.offsetSize = 0;
        this.data = [];
        this.enableInfinite = this.viewAll;

}


    handleViewAll() { 
        // if(this.isRequestPage){
        //     this.enableInfinite = true;
        //     this.viewAll = true;
        //     this.isMyActionsPage = true;
        // }else{
            this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: {
                name: this.myActionsRedirectUrl
            }
        });

      //  }

        
    
}

    handleLoadMore() {
    if (this.isLoading || !this.enableInfinite) {
            return;
        }
        this.isLoading = true;
        this.offsetSize += Number(this.rowSize);
}

    get tableHeight() {
        return (!this.isMyActionsPage && this.data && this.data.length > 0)  ? 'height:500px;' : '';
    }


}