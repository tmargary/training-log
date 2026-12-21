async function storageRequest(path, method = 'GET', data, options = {}) {
  const headers = {'Content-Type':'application/json'};
  if (options.etag) headers['If-None-Match'] = options.etag;
  if (options.baseToken != null) headers['X-Workout-Base-Token'] = options.baseToken;
  if (options.deleteStatus) headers['X-Workout-Delete-Status'] = options.deleteStatus;
  const response = await fetch('/api/store?path=' + encodeURIComponent(path),{
    method, headers, cache:'no-store',
    body:data === undefined ? undefined : JSON.stringify(data),
    signal:options.signal || AbortSignal.timeout(9000),
  });
  if (response.status === 304) return {unchanged:true};
  const result = await response.json();
  if (!response.ok) {
    throw Object.assign(new Error(result.error || 'Cloud storage: ' + response.status),{
      code:result.code || (response.status === 401 ? 'revoked' : 'http_' + response.status),
    });
  }
  return options.withMetadata ? {data:result,etag:response.headers.get('ETag')} : result;
}

function cloudReference(path, collection = false) {
  return {
    doc:id => cloudReference(path + '/' + id),
    collection:id => cloudReference(path + '/' + id,true),
    set:(data, options) => storageRequest(path,'PUT',data,options),
    delete:(data, options) => storageRequest(path,'DELETE',data,options),
    onSnapshot(onData,onError) {
      let timer;
      let active = true;
      let etag;
      let cached;
      async function poll() {
        try {
          const result = await storageRequest(path + (collection ? '/' : ''),'GET',undefined,{etag,withMetadata:true});
          if (!active) return;
          if (!result.unchanged) {
            etag = result.etag;
            cached = result.data;
          }
          const value = cached;
          onData(collection
            ? {docs:value.map(record => ({id:record.id,exists:true,data:() => record.data}))}
            : {exists:value !== null,data:() => value});
        } catch (error) {
          if (active) onError(error);
        } finally {
          if (active) timer = setTimeout(poll,document.hidden ? 20000 : 5000);
        }
      }
      poll();
      return () => {
        active = false;
        clearTimeout(timer);
      };
    },
  };
}

let signedInUser;
window.trainingPlatform = {
  async use(name) {
    if (name === 'db') return {doc:path => cloudReference(path)};
    if (name === 'user') {
      signedInUser ??= fetch('/api/me',{cache:'no-store',signal:AbortSignal.timeout(9000)}).then(async response => {
        if (!response.ok) throw new Error('Sign in required');
        const user = await response.json();
        if (typeof user?.id !== 'string' || !user.id) throw new Error('Account unavailable');
        return user;
      }).catch(error => {
        signedInUser = null;
        throw error;
      });
      const user = await signedInUser;
      return {id:async () => user.id};
    }
    if (name === 'downloads') return {
      async save({filename,data}) {
        const url = URL.createObjectURL(new Blob([data],{type:'application/json'}));
        const link = document.createElement('a');
        link.href = url;
        link.download = filename;
        link.click();
        setTimeout(() => URL.revokeObjectURL(url),30000);
      },
    };
    throw new Error('Unsupported capability');
  },
};
