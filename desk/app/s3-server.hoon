::  s3-server: S3-compatible object store
::
::  Implements a subset of the S3 HTTP API for object storage.
::  Objects are stored in agent state as binary blobs.
::  Auth via AWS Signature V4 presigned URLs.
::
/-  s3, storage
/+  dbug, verb, server, default-agent,
    s3-auth, s3-http, s3-xml
|%
+$  card  card:agent:gall
+$  versioned-state
  $:  state-0
  ==
+$  state-0
  $:  %0
      config=s3-config:s3
      store=object-store:s3
  ==
::  +join-key: reconstruct object key from remaining path segments
::  e.g. rest from /path/to/file.txt -> 'path/to/file.txt'
::  note: Gall strips the trailing mark before on-peek
++  join-key
  |=  segs=*
  ^-  @t
  =/  pax=(list @t)  ;;((list @t) segs)
  ?~  pax  ''
  %-  crip
  =/  rem=(list @t)  pax
  |-  ^-  tape
  ?~  rem  ~
  ?~  t.rem  (trip i.rem)
  "{(trip i.rem)}/{$(rem t.rem)}"
::
++  page-css
  ^-  @t
  '''
  body{font-family:sans-serif;max-width:600px;margin:40px auto;padding:0 20px}
  h1{margin-bottom:20px}
  .field{margin-bottom:16px}
  .field label{display:block;font-weight:bold;margin-bottom:4px}
  .field .val{color:#555;font-family:monospace}
  input[type=text]{width:100%;padding:8px;box-sizing:border-box}
  button{padding:8px 16px;margin-right:8px;cursor:pointer}
  #msg{margin-top:16px;padding:8px;display:none}
  .ok{background:#d4edda;color:#155724}
  .err{background:#f8d7da;color:#721c24}
  '''
::
++  page-js
  ^-  @t
  '''
  var u=document.getElementById('url');
  u.value=localStorage.getItem('jars-url')||'';
  function doSave(){
    localStorage.setItem('jars-url',u.value);
    show('URL saved locally','ok');
  }
  function doCfg(){
    var v=u.value;
    if(!v){show('Enter a URL first','err');return;}
    fetch('/jars',{
      method:'POST',
      headers:{'Content-Type':'application/json'},
      body:JSON.stringify({action:'configure-storage',url:v})
    }).then(function(r){return r.json();})
    .then(function(j){
      if(j.ok) show('Storage configured!','ok');
      else show(j.error||'Failed','err');
    }).catch(function(e){show(e.message,'err');});
  }
  function show(t,c){
    var m=document.getElementById('msg');
    m.textContent=t;m.className=c;m.style.display='block';
  }
  '''
::
++  config-page
  |=  cfg=s3-config:s3
  ^-  octs
  %-  as-octs:mimes:html
  %-  crip
  ;:  weld
    "<!DOCTYPE html><html><head><meta charset='utf-8'><title>Jars</title><style>"
    (trip page-css)
    "</style></head><body><h1>Jars</h1>"
    "<div class='field'><label>Region</label><span class='val'>"
    (trip region.cfg)
    "</span></div>"
    "<div class='field'><label>Access Key</label><span class='val'>"
    (trip access-key-id.credentials.cfg)
    "</span></div>"
    "<div class='field'><label>Site URL</label>"
    "<input type='text' id='url' placeholder='https://example.com'>"
    "</div>"
    "<button onclick='doSave()'>Save URL</button> "
    "<button onclick='doCfg()'>Configure %storage</button>"
    "<div id='msg'></div>"
    "<script>"
    (trip page-js)
    "</script></body></html>"
  ==
--
%-  agent:dbug
=|  state-0
=*  state  -
%+  verb  |
^-  agent:gall
=<
|_  =bowl:gall
+*  this   .
    def    ~(. (default-agent this %|) bowl)
::
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  ?+  -.sign  (on-agent:def wire sign)
      %poke-ack
    ?~  p.sign  `this
    %-  (slog leaf+"s3-server: poke-ack FAIL wire={<wire>}" ~)
    `this
  ==
::
++  on-leave
  |=  =(pole knot)
  ^-  (quip card _this)
  `this
::
++  on-fail   on-fail:def
::
++  on-save
  ^-  vase
  !>(state)
::
++  on-load
  |=  =vase
  ^-  (quip card _this)
  =/  old  !<(versioned-state vase)
  :-  ~
  ?-    -.old
      %0
    this(state old)
  ==
::
++  on-init
  ^-  (quip card _this)
  =/  access-key=@t  (scot %p our.bowl)
  =/  secret-key=@t  (hex-lower-cord:s3-auth (end [3 32] eny.bowl))
  =/  default-config=s3-config:s3
    ['us-east-1' [access-key secret-key]]
  :_  this(config default-config)
  :~  :*  %pass  /eyre/connect
          %arvo  %e  %connect
          [`/jars dap.bowl]
      ==
  ==
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  |^  ?+  mark
        (on-poke:def mark vase)
      ::
          %handle-http-request
        (handle-http !<([@ta inbound-request:eyre] vase))
      ::
          %egg-any
        ?>  =(src our):bowl
        =+  !<(=egg-any:gall vase)
        ?-  -.egg-any
            ?(%15 %16 %20)
          ?.  ?=(%live +<.egg-any)
            ~&  [dap.bowl %egg-any-not-live]
            [~ this]
          (on-load -:!>(*versioned-state) +>.old-state.egg-any)
        ==
      ::
          %noun
        =/  act  !<(* vase)
        ?+  act  (on-poke:def mark vase)
            %print-config
          %-  (slog leaf+"s3-server config:" ~)
          %-  (slog leaf+"  region: {(trip region.config)}" ~)
          %-  (slog leaf+"  access-key: {(trip access-key-id.credentials.config)}" ~)
          %-  (slog leaf+"  secret-key: {(trip secret-access-key.credentials.config)}" ~)
          `this
        ::
            [%configure-storage @]
          =/  domain=@t  +.act
          =/  bucket=@t  'default'
          =/  endpoint=@t  (crip "{(trip domain)}/jars")
          =/  new-store=object-store:s3
            ?~  (~(get by store) bucket)
              (~(put by store) bucket *(map object-key:s3 s3-object:s3))
            store
          :_  this(store new-store)
          :~  [%pass /storage/endpoint %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%set-endpoint endpoint]))]
              [%pass /storage/access-key %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%set-access-key-id access-key-id.credentials.config]))]
              [%pass /storage/secret-key %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%set-secret-access-key secret-access-key.credentials.config]))]
              [%pass /storage/region %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%set-region region.config]))]
              [%pass /storage/bucket %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%add-bucket bucket]))]
              [%pass /storage/current-bucket %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%set-current-bucket bucket]))]
              [%pass /storage/service %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%toggle-service %credentials]))]
          ==
        ==
      ::
          %s3-set-config
        ?>  =(src our):bowl
        =/  new-config  !<(s3-config:s3 vase)
        `this(config new-config)
      ::
          %s3-action
        ?>  =(src our):bowl
        =/  act  !<(s3-action:s3 vase)
        ?-  -.act
            %put-object
          =/  bkt=bucket:s3
            (~(gut by store) bucket-name.act *(map object-key:s3 s3-object:s3))
          =/  new-bkt=bucket:s3  (~(put by bkt) object-key.act s3-object.act)
          =/  new-store=object-store:s3  (~(put by store) bucket-name.act new-bkt)
          =/  cache-url=@t  (object-url bucket-name.act object-key.act)
          :_  this(store new-store)
          (cache-object-cards cache-url s3-object.act)
        ::
            %delete-object
          =/  bkt=(unit bucket:s3)  (~(get by store) bucket-name.act)
          ?~  bkt  `this
          =/  new-bkt=bucket:s3  (~(del by u.bkt) object-key.act)
          =/  new-store=object-store:s3  (~(put by store) bucket-name.act new-bkt)
          =/  cache-url=@t  (object-url bucket-name.act object-key.act)
          :_  this(store new-store)
          (evict-cache-cards cache-url)
        ::
            %create-bucket
          =/  new-store=object-store:s3
            ?~  (~(get by store) bucket-name.act)
              (~(put by store) bucket-name.act *(map object-key:s3 s3-object:s3))
            store
          `this(store new-store)
        ::
            %delete-bucket
          `this(store (~(del by store) bucket-name.act))
        ==
      ==
  ::
  ++  handle-http
    |=  [eyre-id=@ta req=inbound-request:eyre]
    ^-  (quip card _this)
    ::  handle OPTIONS preflight for any path
    ?:  =(method.request.req %'OPTIONS')
      :_  this
      (s3-give:s3-http eyre-id 200 ~ ~)
    ::  parse URL path and query
    =/  [url-path=@t query=@t]
      (extract-query:s3-http url.request.req)
    ::  parse S3 path components
    =/  parsed=(unit [bucket=@t key=(unit @t)])
      (parse-s3-path:s3-http url-path)
    ?~  parsed
      ::  support S3 ListBuckets on root path when authenticated with AWS SigV4
      =/  is-presigned=?
        ?=(^ (find "X-Amz-Signature" (trip query)))
      =/  has-aws-auth=?
        ?=(^ (find-header:s3-http 'authorization' header-list.request.req))
      =/  s3-authed=?
        ?:  is-presigned
          %:  validate-presigned-url:s3-auth
            method.request.req
            url-path
            query
            header-list.request.req
            credentials.config
            region.config
            now.bowl
          ==
        ?:  has-aws-auth
          %:  validate-auth-header:s3-auth
            method.request.req
            url-path
            query
            header-list.request.req
            credentials.config
            region.config
          ==
        %.n
      ?:  s3-authed
        ?:  =(method.request.req %'GET')
          (handle-list-buckets eyre-id)
        :_  this
        %:  s3-give:s3-http
          eyre-id  405
          ~[['content-type' 'application/xml']]
          `(s3-error-xml:s3-http 'MethodNotAllowed' 'Method not supported on service root')
        ==
      ::  root path: serve config page
      ?.  authenticated.req
        :_  this
        %:  s3-give:s3-http
          eyre-id  303
          ~[['location' '/~/login?redirect=/jars']]
          ~
        ==
      ?:  =(method.request.req %'GET')
        :_  this
        %:  s3-give:s3-http
          eyre-id  200
          ~[['content-type' 'text/html']]
          `(config-page config)
        ==
      ?:  =(method.request.req %'POST')
        (handle-config-post eyre-id req)
      :_  this
      (s3-give:s3-http eyre-id 405 ~ ~)
    ::  allow public read access for GET/HEAD on objects
    =/  is-public-read=?
      ?&  ?|(=(method.request.req %'GET') =(method.request.req %'HEAD'))
          ?=(^ key.u.parsed)
      ==
    ::  validate auth: presigned URL, Authorization header, or Eyre session
    =/  is-presigned=?
      ?=(^ (find "X-Amz-Signature" (trip query)))
    =/  has-aws-auth=?
      ?=(^ (find-header:s3-http 'authorization' header-list.request.req))
    =/  authed=?
      ?:  is-public-read  %.y
      ?:  is-presigned
        %:  validate-presigned-url:s3-auth
          method.request.req
          url-path
          query
          header-list.request.req
          credentials.config
          region.config
          now.bowl
        ==
      ?:  has-aws-auth
        ::  reconstruct content-length if missing (Eyre strips it)
        =/  auth-headers=(list [@t @t])
          ?.  ?&  ?=(^ body.request.req)
                  ?=(~ (find-header:s3-http 'content-length' header-list.request.req))
              ==
            header-list.request.req
          [['content-length' (crip (a-co:co p.u.body.request.req))] header-list.request.req]
        =/  result=?
          %:  validate-auth-header:s3-auth
            method.request.req
            url-path
            query
            auth-headers
            credentials.config
            region.config
          ==
        result
      authenticated.req
    ?.  authed
      :_  this
      %:  s3-give:s3-http
        eyre-id  403
        ~[['content-type' 'application/xml']]
        `(s3-error-xml:s3-http 'AccessDenied' 'Authentication failed')
      ==
    ::  dispatch by method
    =/  =bucket-name:s3  bucket.u.parsed
    =/  mkey=(unit object-key:s3)  key.u.parsed
    ?+  method.request.req
      :_  this
      (s3-give:s3-http eyre-id 405 ~ ~)
    ::
        %'PUT'
      ?~  mkey
        (handle-create-bucket eyre-id bucket-name)
      (handle-put-object eyre-id bucket-name u.mkey req)
    ::
        %'GET'
      ?~  mkey
        (handle-list-objects eyre-id bucket-name query)
      (handle-get-object eyre-id bucket-name u.mkey)
    ::
        %'HEAD'
      ?~  mkey
        (handle-head-bucket eyre-id bucket-name)
      (handle-head-object eyre-id bucket-name u.mkey)
    ::
        %'DELETE'
      ?~  mkey
        :_  this
        %:  s3-give:s3-http
          eyre-id  405
          ~[['content-type' 'application/xml']]
          `(s3-error-xml:s3-http 'MethodNotAllowed' 'DELETE not supported on buckets')
        ==
      (handle-delete-object eyre-id bucket-name u.mkey)
    ==
  ::
  ++  handle-put-object
    |=  [eyre-id=@ta =bucket-name:s3 =object-key:s3 req=inbound-request:eyre]
    ^-  (quip card _this)
    =/  bkt=bucket:s3
      (~(gut by store) bucket-name *(map object-key:s3 s3-object:s3))
    =/  mcopy-source=(unit @t)
      (find-header:s3-http 'x-amz-copy-source' header-list.request.req)
    ?~  mcopy-source
      =/  body=octs
        ?~  body.request.req
          [0 0]
        u.body.request.req
      =/  content-type=@t
        %+  fall
          (find-header:s3-http 'content-type' header-list.request.req)
        'application/octet-stream'
      =/  metadata=(map @t @t)
        (metadata-from-headers:s3-http header-list.request.req)
      =/  etag=@t  (etag-from-octs:s3-http body)
      =/  obj=s3-object:s3
        :*  body
            content-type
            etag
            now.bowl
            metadata
        ==
      =/  new-bkt=bucket:s3  (~(put by bkt) object-key obj)
      =/  new-store=object-store:s3  (~(put by store) bucket-name new-bkt)
      =/  cache-url=@t  (object-url bucket-name object-key)
      :_  this(store new-store)
      %+  weld
        (cache-object-cards cache-url obj)
      %:  s3-give:s3-http
        eyre-id  200
        ~[['etag' etag] ['content-length' '0']]
        ~
      ==
    =/  parsed-source=(unit [bucket=@t key=@t])
      (parse-copy-source:s3-http u.mcopy-source)
    ?~  parsed-source
      :_  this
      %:  s3-give:s3-http
        eyre-id  400
        ~[['content-type' 'application/xml']]
        `(s3-error-xml:s3-http 'InvalidArgument' 'Invalid x-amz-copy-source header')
      ==
    =/  src-bkt=(unit bucket:s3)
      (~(get by store) bucket.u.parsed-source)
    ?~  src-bkt
      :_  this
      %:  s3-give:s3-http
        eyre-id  404
        ~[['content-type' 'application/xml']]
        `(s3-error-xml:s3-http 'NoSuchBucket' 'The specified bucket does not exist')
      ==
    =/  src-obj=(unit s3-object:s3)
      (~(get by u.src-bkt) key.u.parsed-source)
    ?~  src-obj
      :_  this
      %:  s3-give:s3-http
        eyre-id  404
        ~[['content-type' 'application/xml']]
        `(s3-error-xml:s3-http 'NoSuchKey' 'The specified key does not exist')
      ==
    =/  metadata-directive=@t
      (crip (cass (trip (fall (find-header:s3-http 'x-amz-metadata-directive' header-list.request.req) 'COPY'))))
    =/  new-metadata=(map @t @t)
      ?:  =(metadata-directive 'replace')
        (metadata-from-headers:s3-http header-list.request.req)
      metadata.u.src-obj
    =/  copied-content-type=@t
      ?:  =(metadata-directive 'replace')
        (fall (find-header:s3-http 'content-type' header-list.request.req) content-type.u.src-obj)
      content-type.u.src-obj
    =/  copied=s3-object:s3
      :*  data.u.src-obj
          copied-content-type
          etag.u.src-obj
          now.bowl
          new-metadata
      ==
    =/  copied-bkt=bucket:s3  (~(put by bkt) object-key copied)
    =/  copied-store=object-store:s3  (~(put by store) bucket-name copied-bkt)
    =/  xml-body=octs  (copy-object-result:s3-xml etag.copied last-modified.copied)
    :_  this(store copied-store)
    %:  s3-give:s3-http
      eyre-id  200
      ~[['content-type' 'application/xml'] ['etag' etag.copied]]
      `xml-body
    ==
  ::
  ++  handle-get-object
    |=  [eyre-id=@ta =bucket-name:s3 =object-key:s3]
    ^-  (quip card _this)
    =/  bkt=(unit bucket:s3)  (~(get by store) bucket-name)
    ?~  bkt
      :_  this
      %:  s3-give:s3-http
        eyre-id  404
        ~[['content-type' 'application/xml']]
        `(s3-error-xml:s3-http 'NoSuchBucket' 'The specified bucket does not exist')
      ==
    =/  obj=(unit s3-object:s3)  (~(get by u.bkt) object-key)
    ?~  obj
      :_  this
      %:  s3-give:s3-http
        eyre-id  404
        ~[['content-type' 'application/xml']]
        `(s3-error-xml:s3-http 'NoSuchKey' 'The specified key does not exist')
      ==
    =/  response-headers=(list [@t @t])
      %+  weld
        :~  ['content-type' content-type.u.obj]
            ['etag' etag.u.obj]
            ['last-modified' (da-to-http-date:s3-http last-modified.u.obj)]
        ==
      (metadata-headers:s3-http metadata.u.obj)
    :_  this
    %:  s3-give:s3-http
      eyre-id  200
      response-headers
      `data.u.obj
    ==
  ::
  ++  handle-head-object
    |=  [eyre-id=@ta =bucket-name:s3 =object-key:s3]
    ^-  (quip card _this)
    =/  bkt=(unit bucket:s3)  (~(get by store) bucket-name)
    ?~  bkt
      :_  this
      (s3-give:s3-http eyre-id 404 ~ ~)
    =/  obj=(unit s3-object:s3)  (~(get by u.bkt) object-key)
    ?~  obj
      :_  this
      (s3-give:s3-http eyre-id 404 ~ ~)
    =/  response-headers=(list [@t @t])
      %+  weld
        :~  ['content-type' content-type.u.obj]
            ['content-length' (crip (a-co:co p.data.u.obj))]
            ['etag' etag.u.obj]
            ['last-modified' (da-to-http-date:s3-http last-modified.u.obj)]
        ==
      (metadata-headers:s3-http metadata.u.obj)
    :_  this
    %:  s3-give:s3-http
      eyre-id  200
      response-headers
      ~
    ==
  ::
  ++  handle-head-bucket
    |=  [eyre-id=@ta =bucket-name:s3]
    ^-  (quip card _this)
    ?~  (~(get by store) bucket-name)
      :_  this
      (s3-give:s3-http eyre-id 404 ~ ~)
    :_  this
    (s3-give:s3-http eyre-id 200 ~ ~)
  ::
  ++  handle-list-buckets
    |=  eyre-id=@ta
    ^-  (quip card _this)
    =/  bucket-names=(list @t)
      %+  sort
        ~(tap in ~(key by store))
      aor
    =/  xml-body=octs
      (list-buckets-result:s3-xml bucket-names now.bowl)
    :_  this
    %:  s3-give:s3-http
      eyre-id  200
      ~[['content-type' 'application/xml']]
      `xml-body
    ==
  ::
  ++  handle-delete-object
    |=  [eyre-id=@ta =bucket-name:s3 =object-key:s3]
    ^-  (quip card _this)
    =/  bkt=(unit bucket:s3)  (~(get by store) bucket-name)
    ?~  bkt
      :_  this
      (s3-give:s3-http eyre-id 204 ~[['content-length' '0']] ~)
    =/  new-bkt=bucket:s3  (~(del by u.bkt) object-key)
    =/  new-store=object-store:s3  (~(put by store) bucket-name new-bkt)
    =/  cache-url=@t  (object-url bucket-name object-key)
    :_  this(store new-store)
    %+  weld
      (evict-cache-cards cache-url)
    (s3-give:s3-http eyre-id 204 ~[['content-length' '0']] ~)
  ::
  ++  handle-create-bucket
    |=  [eyre-id=@ta =bucket-name:s3]
    ^-  (quip card _this)
    =/  new-store=object-store:s3
      ?~  (~(get by store) bucket-name)
        (~(put by store) bucket-name *(map object-key:s3 s3-object:s3))
      store
    :_  this(store new-store)
    (s3-give:s3-http eyre-id 200 ~[['content-length' '0']] ~)
  ::
  ++  handle-list-objects
    |=  [eyre-id=@ta =bucket-name:s3 query=@t]
    ^-  (quip card _this)
    =/  bkt=(unit bucket:s3)  (~(get by store) bucket-name)
    ?~  bkt
      :_  this
      %:  s3-give:s3-http
        eyre-id  404
        ~[['content-type' 'application/xml']]
        `(s3-error-xml:s3-http 'NoSuchBucket' 'The specified bucket does not exist')
      ==
    =/  params=(map @t @t)  (parse-query-params:s3-auth query)
    =/  prefix=(unit @t)  (~(get by params) 'prefix')
    =/  max-keys=@ud
      %+  fall
        (bind (~(get by params) 'max-keys') |=(v=@t (fall (rush v dem) 1.000)))
      1.000
    =/  all-objects=(list [key=@t obj=s3-object:s3])
      ~(tap by u.bkt)
    =/  filtered=(list [key=@t obj=s3-object:s3])
      ?~  prefix  all-objects
      %+  skim  all-objects
      |=  [key=@t *]
      =/  prefix-tape=tape  (trip u.prefix)
      =/  key-tape=tape  (trip key)
      =(prefix-tape (scag (lent prefix-tape) key-tape))
    =/  sorted=(list [key=@t obj=s3-object:s3])
      %+  sort  filtered
      |=  [[a=@t *] [b=@t *]]
      (aor a b)
    =/  truncated=(list [key=@t obj=s3-object:s3])
      (scag max-keys sorted)
    =/  key-count=@ud  (lent truncated)
    =/  is-truncated=?  (gth (lent sorted) max-keys)
    =/  xml-body=octs
      %:  list-bucket-result:s3-xml
        bucket-name
        prefix
        truncated
        is-truncated
        key-count
        max-keys
      ==
    :_  this
    %:  s3-give:s3-http
      eyre-id  200
      ~[['content-type' 'application/xml']]
      `xml-body
    ==
  ::
  ++  handle-config-post
    |=  [eyre-id=@ta req=inbound-request:eyre]
    ^-  (quip card _this)
    ?~  body.request.req
      :_  this
      %:  s3-give:s3-http
        eyre-id  400
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html '{"ok":false,"error":"empty body"}')
      ==
    =/  jon=(unit json)  (de:json:html q.u.body.request.req)
    ?~  jon
      :_  this
      %:  s3-give:s3-http
        eyre-id  400
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html '{"ok":false,"error":"invalid json"}')
      ==
    ?.  ?=([%o *] u.jon)
      :_  this
      %:  s3-give:s3-http
        eyre-id  400
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html '{"ok":false,"error":"expected object"}')
      ==
    =/  act=(unit json)  (~(get by p.u.jon) 'action')
    =/  url=(unit json)  (~(get by p.u.jon) 'url')
    ?.  &(?=([~ %s *] act) ?=([~ %s *] url))
      :_  this
      %:  s3-give:s3-http
        eyre-id  400
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html '{"ok":false,"error":"missing action or url"}')
      ==
    ?.  =('configure-storage' p.u.act)
      :_  this
      %:  s3-give:s3-http
        eyre-id  400
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html '{"ok":false,"error":"unknown action"}')
      ==
    =/  domain=@t  p.u.url
    =/  bucket=@t  'default'
    =/  endpoint=@t  (crip "{(trip domain)}/jars")
    =/  new-store=object-store:s3
      ?~  (~(get by store) bucket)
        (~(put by store) bucket *(map object-key:s3 s3-object:s3))
      store
    :_  this(store new-store)
    %+  weld
      %:  s3-give:s3-http
        eyre-id  200
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html '{"ok":true}')
      ==
    ^-  (list card)
    :~  [%pass /storage/endpoint %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%set-endpoint endpoint]))]
        [%pass /storage/access-key %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%set-access-key-id access-key-id.credentials.config]))]
        [%pass /storage/secret-key %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%set-secret-access-key secret-access-key.credentials.config]))]
        [%pass /storage/region %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%set-region region.config]))]
        [%pass /storage/bucket %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%add-bucket bucket]))]
        [%pass /storage/current-bucket %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%set-current-bucket bucket]))]
        [%pass /storage/service %agent [our.bowl %storage] %poke %storage-action !>(^-(action:storage [%toggle-service %credentials]))]
    ==
  --
::
++  on-peek
  |=  =(pole knot)
  ^-  (unit (unit cage))
  ?+  pole  (on-peek:def `path`pole)
    ::
    ::  .^(json %gx /=s3-server=/config/json)
    [%x %config ~]
      =/  =json
        %-  pairs:enjs:format
        :~  ['region' s+region.config]
            ['accessKeyId' s+access-key-id.credentials.config]
            ['secretAccessKey' s+secret-access-key.credentials.config]
        ==
      ``json+!>(json)
    ::
    ::  .^(noun %gx /=s3-server=/buckets/noun)
    ::  .^(json %gx /=s3-server=/buckets/json)
    [%x %buckets ~]
      ``s3-buckets+!>(~(key by store))
    ::
    ::  .^(? %gx /=s3-server=/bucket/[name]/noun)
    [%x %bucket name=@ ~]
      ``noun+!>((~(has by store) name.pole))
    ::
    ::  .^((list @t) %gx /=s3-server=/bucket/[name]/keys/noun)
    [%x %bucket name=@ %keys ~]
      =/  bkt=(unit bucket:s3)  (~(get by store) name.pole)
      ?~  bkt  [~ ~]
      =/  keys=(list @t)
        %+  sort  ~(tap in ~(key by u.bkt))
        aor
      ``noun+!>(keys)
    ::
    ::  .^(s3-object %gx /=s3-server=/bucket/[name]/object/[key...]/noun)
    [%x %bucket name=@ %object rest=*]
      =/  =object-key:s3  (join-key rest.pole)
      =/  bkt=(unit bucket:s3)  (~(get by store) name.pole)
      ?~  bkt  [~ ~]
      =/  obj=(unit s3-object:s3)  (~(get by u.bkt) object-key)
      ?~  obj  [~ ~]
      ``noun+!>(u.obj)
    ::
    ::  .^(octs %gx /=s3-server=/bucket/[name]/data/[key...]/noun)
    [%x %bucket name=@ %data rest=*]
      =/  =object-key:s3  (join-key rest.pole)
      =/  bkt=(unit bucket:s3)  (~(get by store) name.pole)
      ?~  bkt  [~ ~]
      =/  obj=(unit s3-object:s3)  (~(get by u.bkt) object-key)
      ?~  obj  [~ ~]
      ``noun+!>(data.u.obj)
    ::
    ::  .^(? %gx /=s3-server=/bucket/[name]/has/[key...]/noun)
    [%x %bucket name=@ %has rest=*]
      =/  =object-key:s3  (join-key rest.pole)
      =/  bkt=(unit bucket:s3)  (~(get by store) name.pole)
      ?~  bkt  ``noun+!>(%.n)
      ``noun+!>((~(has by u.bkt) object-key))
    ::
    ::  .^(json %gx /=s3-server=/bucket/[name]/meta/[key...]/json)
    [%x %bucket name=@ %meta rest=*]
      =/  =object-key:s3  (join-key rest.pole)
      =/  bkt=(unit bucket:s3)  (~(get by store) name.pole)
      ?~  bkt  [~ ~]
      =/  obj=(unit s3-object:s3)  (~(get by u.bkt) object-key)
      ?~  obj  [~ ~]
      =/  =json
        %-  pairs:enjs:format
        :~  ['contentType' s+content-type.u.obj]
            ['etag' s+etag.u.obj]
            ['lastModified' s+(scot %da last-modified.u.obj)]
            ['size' (numb:enjs:format p.data.u.obj)]
            :-  'metadata'
            %-  pairs:enjs:format
            %+  turn  ~(tap by metadata.u.obj)
            |=  [k=@t v=@t]
            [k s+v]
        ==
      ``json+!>(json)
  ==
::
++  on-arvo
  |=  [=(pole knot) =sign-arvo]
  ^-  (quip card _this)
  ?+  pole
    `this
  ::
      [%eyre %connect ~]
    ?>  ?=([%eyre %bound *] sign-arvo)
    `this
  ==
::
++  on-watch
  |=  =(pole knot)
  ^-  (quip card _this)
  ?+    pole  (on-watch:def `path`pole)
      [%http-response eyre-id=@ta ~]
    `this
  ==
--
::
|%
::
::  +object-url: build the Eyre URL for a stored object
++  object-url
  |=  [=bucket-name:s3 =object-key:s3]
  ^-  @t
  (crip "/jars/{(trip bucket-name)}/{(trip object-key)}")
::
::  +cache-object-cards: build %set-response card to cache an object in Eyre
++  cache-object-cards
  |=  [url=@t obj=s3-object:s3]
  ^-  (list card)
  :~  :*  %pass  /eyre/cache
          %arvo  %e
          %set-response  url
          %-  some
          ^-  cache-entry:eyre
          :*  %.n
              :-  %payload
              ^-  simple-payload:http
              :_  (some data.obj)
              :-  200
              :~  ['Content-Type' content-type.obj]
                  ['ETag' etag.obj]
              ==
          ==
      ==
  ==
::
::  +evict-cache-cards: build %set-response card to remove a cached object
++  evict-cache-cards
  |=  url=@t
  ^-  (list card)
  :~  [%pass /eyre/cache %arvo %e %set-response url ~]
  ==
--
