import { LightningElement,api,track,wire } from 'lwc';
import getData from '@salesforce/apex/MyActionsDataTableController.getData';
import { NavigationMixin } from 'lightning/navigation';
export default class MyActionDataTable extends NavigationMixin(LightningElement) {
 @api objectName;     
    @api fieldSetName;  
    @api tableLabel;
    @api rowSize=5;
    @api columnHeader;
    @api rowLabel;
    @track columns = [];
    @track data = [];
    sortedBy ='';
    sortedDirection = 'desc';
    offsetSize = 0;
    isLoading = false;
    enableInfinite = false;
    viewAll =false;

    @wire(getData, {
        objectName: '$objectName',
        fieldSetName: '$fieldSetName',
        sortBy : '$sortedBy',
        sortDirection : '$sortedDirection' ,
        rowSize :'$rowSize',
        offsetSize: '$offsetSize'
    })
    wiredData({ data, error }) {
        if (data) {
            let fieldSetColumns = data.columns.map(col => ({
                label: col.label,
                fieldName: col.fieldName,
                type: col.type == 'DATETIME' ? 'date' : col.type  ,
                sortable: true
            }));

             const reviewStepColumn = {
            label: this.columnHeader,
            type: 'button',
            sortable: false,
            typeAttributes: {
                label: this.rowLabel, 
                name: 'view',
                variant: 'base'
            }
        };

            this.columns = [...fieldSetColumns, reviewStepColumn];
            if (this.offsetSize === 0) {
            this.data = data.records;
            } else {
                this.data = [...this.data, ...data.records];
            }

        this.isLoading = false;
        if (data.records.length < Number(this.rowSize)) {
        this.enableInfinite = false;
}

        } else if (error) {
            console.error(error);
        }
    }

  

    handleRowAction(event) {
    const row = event.detail.row;
    this[NavigationMixin.Navigate]({
        type: 'standard__recordPage',
        attributes: {
            recordId: row.Id,
            objectApiName: this.objectName,
            actionName: 'view'
        }
    });
} 

handleSort(event) {
    const { fieldName, sortDirection } = event.detail;
    console.log('fieldName', fieldName);
    console.log('sortDirection', sortDirection);

    this.sortedBy = fieldName;
    this.sortedDirection = sortDirection;

    this.offsetSize = 0;
    this.data = [];
    this.enableInfinite = this.viewAll;

}

handleViewAll() {
    this.viewAll =true;
    this.enableInfinite = true;
   
}

handleLoadMore() {
   if (this.isLoading || !this.enableInfinite) {
        return;
    }

    this.isLoading = true;

    this.offsetSize += Number(this.rowSize);
}

get tableHeight() {
    return this.viewAll ? 'height:500px;' : '';
}

}