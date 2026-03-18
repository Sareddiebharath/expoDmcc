import { LightningElement,api,track,wire } from 'lwc';
import getData from '@salesforce/apex/MyActionsDataTableController.getMyActions';
import { NavigationMixin } from 'lightning/navigation';
export default class MyActionDataTable extends NavigationMixin(LightningElement) {
    @api objectName;     
    @api fieldSetName;  
    @api tableLabel;
    @api rowSize=5;
    @api columnHeader;
    @api rowLabel;
    @api isMyActionsPage = false;
    @api myActionsRedirectUrl;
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


    connectedCallback() {
        if (this.isMyActionsPage) {
            this.enableInfinite = true;
            this.viewAll = true;
        }

}

    @wire(getData, {
        filtervalue: 'none',
        sortBy : '$sortedBy',
        sortDirection : '$sortedDirection' ,
        rowSize :'$rowSize',
        offsetSize: '$offsetSize'
    })

    wiredData({ data, error }) {
        if (data) {
            console.log('data', data);
            console.log('data.columns', data.columns);
            console.log('data.records', data.records);
            let fieldSetColumns = data.columns.map(col => {

        if(col.fieldName === 'srNumber'){
            return {
                label: col.label,
                fieldName: 'srNumber',
                type: 'button',
                sortable: true,
                typeAttributes: {
                    label: { fieldName: 'srNumber' },
                    name: 'viewRecord',
                    variant: 'base'
                }
            };
        }

        return {
            label: col.label,
            fieldName: col.fieldName,
            type: col.type === 'DATETIME' ? 'date' : col.type,
            sortable: true
        };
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

        if (actionName === 'viewRecord') {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: row.recordId,
                    objectApiName: 'Service_Request__c',
                    actionName: 'view'
                }
            });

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
        this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: {
                name: this.myActionsRedirectUrl
            }
        });
    
}

    handleLoadMore() {
    if (this.isLoading || !this.enableInfinite) {
            return;
        }
        this.isLoading = true;
        this.offsetSize += Number(this.rowSize);
}

    get tableHeight() {
        return (this.isMyActionsPage && this.data && this.data.length > 0)  ? 'height:500px;' : '';
    }


}