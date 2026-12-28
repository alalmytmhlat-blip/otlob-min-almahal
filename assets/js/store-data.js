(function(){
  const KEY='otlob_store_v1';
  const initial={
    store:{name:'متجر مواد البناء',description:'تصفح الأصناف وجهز طلبك بسهولة',slug:'demo-store',whatsapp:'',logoText:'م',address:''},
    categories:[{id:'c1',name:'مواد البناء'},{id:'c2',name:'السباكة'},{id:'c3',name:'الأدوات الكهربائية'},{id:'c4',name:'أدوات الورش'}],
    products:[
      {id:'p1',name:'أسمنت',categoryId:'c1',description:'حدد النوع والكمية المطلوبة',unit:'كيس',options:['كيس','طن'],icon:'▤',active:true},
      {id:'p2',name:'حديد تسليح',categoryId:'c1',description:'اكتب المقاس المطلوب في الملاحظة',unit:'عود',options:['عود','ربطة'],icon:'⌁',active:true},
      {id:'p3',name:'مواسير PVC',categoryId:'c2',description:'اختر الوحدة وأضف المقاس في الملاحظة',unit:'حبة',options:['حبة','طول'],icon:'◉',active:true},
      {id:'p4',name:'حنفيات وخلاطات',categoryId:'c2',description:'حدد الشكل أو المقاس في الملاحظة',unit:'حبة',options:['حبة'],icon:'♧',active:true},
      {id:'p5',name:'دريل كهربائي',categoryId:'c3',description:'اكتب المواصفات المطلوبة',unit:'حبة',options:['حبة'],icon:'⚙',active:true},
      {id:'p6',name:'عدة يدوية',categoryId:'c4',description:'حدد نوع العدة المطلوبة',unit:'قطعة',options:['قطعة','طقم'],icon:'🔧',active:true}
    ]
  };
  function read(){try{const v=JSON.parse(localStorage.getItem(KEY));if(v&&v.store&&Array.isArray(v.products))return v;}catch(e){}return structuredClone(initial);}
  function save(data){localStorage.setItem(KEY,JSON.stringify(data));}
  window.StoreData={KEY,initial,read,save};
})();