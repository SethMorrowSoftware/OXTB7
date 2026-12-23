script "CoreGraphicsPngResults"
/*
PNG files of the kinds libpng does the most for (16 bits a sample,
interlacing, palettes, a transparent colour, a gamma), each with the
pixels 7.4.5 (libpng 1.5.26) gave for it: the size, and the MD5 of the
imageData and of the alphaData. libpng is now 1.6.59, and an update of it
that changes a picture a stack shows fails here. The files were made for
this test (tools are not needed to make them again: each is here whole).

What export gives is held too: the picture exported as PNG and read back
is the same pixels.
*/

private command __Picture pName, pWidth, pHeight, pPixels, pAlpha, pPng
   local tData, tOut
   put base64Decode(pPng) into tData
   if there is not an image "PngResults" then create image "PngResults"
   set the text of image "PngResults" to tData
   TestAssert pName & ": its size", the width of image "PngResults" is pWidth and the height of image "PngResults" is pHeight
   TestAssert pName & ": its pixels", base64Encode(md5Digest(the imageData of image "PngResults")) is pPixels
   TestAssert pName & ": its alpha", base64Encode(md5Digest(the alphaData of image "PngResults")) is pAlpha
   export image "PngResults" to tOut as PNG
   if there is not an image "PngResultsBack" then create image "PngResultsBack"
   set the text of image "PngResultsBack" to tOut
   -- (the colour under a pixel that shows nothing is not kept by export,
   -- in 7.4.5 as here: only what shows is compared there)
   TestAssert pName & ": exported and read back, the same alpha", \
         the alphaData of image "PngResultsBack" is the alphaData of image "PngResults"
   if numToByte(0) is not in the alphaData of image "PngResults" then
      TestAssert pName & ": exported and read back, the same pixels", \
            the imageData of image "PngResultsBack" is the imageData of image "PngResults"
   end if
end __Picture

on TestPngPicturesDecodeAsTheyDid
   local tWas
   put the defaultStack into tWas
   create invisible stack "PngResultsStack"
   set the defaultStack to "PngResultsStack"
   __Picture "grey, 16 bits, interlaced", 7, 5, "DFGfMcK1wfJy9WqJ++XZgA==", "eTHbyupOtuSxKl6MKuMfiQ==", \
         "iVBORw0KGgoAAAANSUhEUgAAAAcAAAAFEAAAAAGLZkXRAAAAWUlEQVR4nGMQkWbg0GFQkNMQZ+CQUzJn0JCSc2fg55KRNXKx" & \
         "s2YQ5hSQVDVhkJaXtzB3YTBXMfOI9WQQk1GRc3LwMbN1ScxILGAwUrNy8Qh0SoyJz0kt7gEAr6MOofhWOo4AAAAASUVORK5C" & \
         "YII="
   __Picture "a palette of 16, interlaced", 7, 5, "FnrxOGq+Rvvbp31yk0u7Pg==", "eTHbyupOtuSxKl6MKuMfiQ==", \
         "iVBORw0KGgoAAAANSUhEUgAAAAcAAAAFBAMAAAEMs9t9AAAAMFBMVEUpxRXpfJV0uXkBOu6VS6HoY5YVE8ACCsbhvSUVpjbo" & \
         "KrzgHMjP0FAc1kXjDohp8icN2UdxAAAAKUlEQVR4nGPYwxDJcJFBieELw9I0BokMhrcmDKxPGORrSr8zHNomuAEAnQ4K0mNO" & \
         "ApIAAAAASUVORK5CYII="
   __Picture "RGBA, 16 bits, interlaced", 7, 5, "W1KxVJcMgThKD+2JTklx3A==", "vx1L3fY9WJeWlmb5ZKzZMw==", \
         "iVBORw0KGgoAAAANSUhEUgAAAAcAAAAFEAYAAAGuDRoNAAABLklEQVR4nAEjAdz+ABESICY6QDc+AB8hHzUyOC84ABUsExsw" & \
         "LzUzOj9gVVZfgGsAESwWMDFFOldfUm10W3qEewAdGh4mNjdRRmpldGBvjXmaAAAXHzMxKzdVR2BrUnp6dYCEfoOFrbW9wMnQ" & \
         "yczJ3uTpAAInJjRAO0hTRF1MdF1lbmpxh6KanKqtxQAUJjA/Ojs5Q1lUcIF6aoZ9jo+LoaWrrbgAMztIOUNCRWtlZHB2iJac" & \
         "pa+UtbCvwbTHAAMVIzEqLz8+RD9MXm90hXeEmaClsJmdrKzLucfl0uLs4O4BBA0eKxcbJkZDSE1fZWFzX4R7haGBACceKCIs" & \
         "VTxKXFxjbHt5kI2Ao4+drbav1Mzh4dbY9OELDfsQHy4gHz4rLlhEVEt1dWhkc4OXp5ymx/5xiSm/z6gAAAAASUVORK5CYII="
   __Picture "RGB with a gamma of 0.45455", 20, 20, "loIoeZOma620daimHGwuUQ==", "8Ib9cfVo4hJqUNrLLeIDeg==", \
         "iVBORw0KGgoAAAANSUhEUgAAABQAAAAUCAIAAAAC64paAAAABGdBTUEAALGPC/xhBQAABM9JREFUeJwBxAQ7+wAgLBYtLS45" & \
         "R0tcaHNbY2l2lIOVh6GqucOpsd3H6df27Af+BhAiGjERJEMsTUxARFZka3ZwgIWHnJOtu6IAKhQsQkhLOVBlYV9qaIZyj5SO" & \
         "lJOerL+wwNPl5NTxBugUDg0oGSkqMDwsNGBaY1tyYXGBl4mDrqyuqLfKADQ4SVNLX0hxZ298gZSbfJCvmrmwzLDJ0Mbg1+QE" & \
         "AwP8DwokIiQ6QkdFPWFsZV5+cZF1kYKJlbKxwsO5xgA1UElXUWhpanqFhnh+kY2jp66/tcG6xcjV9fEJDAAcIg40OitGLTRS" & \
         "UFlgXnRpfn2Sm6qfk6nAuNS3zOcAUk9JYG5dZ22IdKGKl5yfpL3StcbL5+bv/fUB9/8SGQ4jQjhMOFREXFdbaYJsh4yHjLG0" & \
         "vb6vx7XM1c/bAFVgVHZ3gIOWj5CSoJqzt83Gvsrq3PDpAf4M+QIsHzM4Kyw7SmREaVxdenWGfY2ll6Kytq2/tcfi4+D14QBZ" & \
         "aWmKhX2Lip+Qu6qltrHN0Ozt1t/07xUJHhIpFBw0Lj9IYl5tWGluhHaFn5yvt5i7uL7V3Ofp2+//9OwAZ3F6e3h+ppGWsqbB" & \
         "v8fRxO3o7+IDFQ0eEgswKCM1SzhhUl9Ufm+Ki5iapqWxu6O0wr7Hwtfj4u//Aw4NAHeUlZeKsZvAs7vR0djk6OTl4+oRAgAi" & \
         "Fx4wHj0vPVBfb2BjaYKNd4WSkJufqsS+wr/dx/TlAe3vBwcSHwB4g5aNmJnGv8ba0ejK1+Ho7+71CgkWMCMqKzpRR0RobHJy" & \
         "eYV0lZ6SoqWbscO6wb7Y0unm9P0HAw4TMDYAkpSgmLmm0b7V0ebw+//1CvkbEiMiF0NFLDs8RmNZVn9mcJSCoqqSl6i0sMvU" & \
         "0MXL2vX6+PP1IyYkIz0sAJypnru40drL293zA+b98RUiHi0tKSRDSVljYWhugId0gneenrCtt8G6tb7X1OXw+/wKEfkMCSwa" & \
         "HTRIPQCwwdDIyMfb1vTl8vYUFQsRDC4pNkBVUEFdXmZ1gnWPkpuIqra5ucnCy8TE6t7r3wb2ChoRCywXJT0xVl8AurbExsvc" & \
         "4+UHBQIaHiQsNSw3PT8/YFpWc3N7e5SIgJ6em7zEt827z9zV6e7n7PH5BRQaIzw5OzFPPUJUAMK90Nnf3/bo8wUeBh0vJiYo" & \
         "O1hBWE5eWW59dpShipu0rLe30MzgzuPu3N4K8w8VCiwQHjE1OD1eQ1RRcgDP1uTw5gb7DREiFSIaIEU8WFZYYU91c4l/k4WZ" & \
         "jpCipa3HuN3g7NDc9gMJ8AYTBSAdLCQ9PUlZRF5VfXUA2fnz6AgaGgojHy48JDAyUVZrX2h0ZXeGeJqHmaypstDTxsXi5uDa" & \
         "+wsAEhwZHCYmLC9HWmBZbHFcgYCJAOv39vP/GiEaLSUsUFhfWl5ycGtseZSZlperoqC7rsK/wcXl8/HrCgkGCwwRJSo1K05N" & \
         "RFRcdWN3h3SMhQDz9vgMHxE6QUk8U0hLWl5admGBjpiVpLGir8S7ysjG4PDX6gQJ/PoYJSkgJjcpNlJGYWlsYHJ5kHeLhogA" & \
         "FR0YDSc8NyowSl1QT1R1ZIZ/lKGFraa2xqjL0d3kz9b26f8CAvohLSsrPDdOSkBOWGhaboWMeYSVmY6yl0NR/jNaLJYAAAAA" & \
         "SUVORK5CYII="
   __Picture "RGBA, 16 bits, with a gamma of 1", 20, 20, "DK8MT6QVcWy0p9Im9tbLuw==", "YEYUWbxKcxnsvKkisOjYyQ==", \
         "iVBORw0KGgoAAAANSUhEUgAAABQAAAAUEAYAAADdGcFOAAAABGdBTUEAAYagMeiWXwAAClNJREFUeJwNlsmrLO9Zx2uueut9" & \
         "6x1qHrrG7q6eznBzboyLoKJkYTBuJJLoQshCSPILRF0EAhHNwoUgbhTBgK4cEDGLbLxiQCSbrESNEJEshBDv0Ke7T58eqmvo" & \
         "Ks8/8Dxf+H4/3+cRxsvbsPypT3/qZ3/pN7/0td/75h987U+++aff/oc33//Hf//eD//nBz9c/6/Um/ZY/8Tk9hfuf/mzn/7K" & \
         "V778O7/1jd//s7/5429966/evPmPf/7Xn/zX+SRJsuDS4lU2+9RP/+Jnf+OLv/rVL//ub3/9L//u7//8zXe+9/03//2j3Y9+" & \
         "stXZyXZX459Z3H3yE5/8lS984fNf/cOPvv5Hf/HX3/7b737nu//0L//5b4cfv+9aMQLIvvnYz3/m537tcx999OvfEM5XdTJL" & \
         "dzwIReFZEa2Q8yba8AzgxhJ0cEs+DgYlgONjWtZJq4wq7ypFQdbpmXYz81hHiT3edczDibyIQe66puXUCm5V+eEOiHtzK157" & \
         "zw70jDrkOO0bjTuVpXo7V5BxKx8emITJU48NU19wBOWa1etHCVKBVyvn2iJ+8ixEVzJwWxv6l1rJa+WUTbmmJcklTwcvNGpV" & \
         "ErFd0T6y1jlMQDtpDdQi4jf63YlTJWU+Ru6rhXaKuwKvz4rF8zEtk9UNND5spHpePsCA5o9SZxSG5p+0qZsGrYj30G/dSsvf" & \
         "0cTR7z1gieSUpe0zNuYBiqNILQhSAlnK5Jng6Xwe4Ek0S2ahq7C58Uj0mV2bZys+ojyVmFqeuGviGyurl9Owks1sOjwS0IFp" & \
         "A2GJNB5eja0BUF/5DmzR8qnev2ulJPXv0LR9gqNoaNjBbzZYbQPKraswgsn8otxaI6jZjvPWVp0BFATYSgIAr3BSeyULYV9Y" & \
         "1fK46aEg35qCUTzT/4sbfPS1HZyh4BjHDAHwcHQq/OyZ0yJxPuCuDl8kjwSvUeCNKVnwQ1wb4kkZsabyYzGuFaewp2caxc5r" & \
         "5vUns+9xMT/wgoXm1t6xTOqk6vS21BU4iEBVNuciXIT9atgNCD7nOY50u9BFko8cUWxvJGeiYwU0gkOBS4NyKHR0jt0SPV1e" & \
         "4+ku1FaNVgdVGhStaThw41VMHFd06OZpKErqcEOaV2C6cCNDfcZjU+JlNGWdYC+u3ckRVWM5jTjb3D6G0zNLN8ubWD/QUJpw" & \
         "nXP1Ro78MKUWlYWNjms38PORfq237IixGWLCWOIyKg3iWQ9WnND0lJ5qG4Yn+vo4PI5BKDgkOqYfXsQOITBw8U6Um/mYICRF" & \
         "+YphirzUkI0ZOcis3QpwbzKqyGGftM1U2gtjJ8zq2fUJ6f6EBPfullni6w9nllmQOkclV2NJinOOgmVJALq0MxpA3l1IyHoq" & \
         "HF25SgOT161NlCvvlYwUAq2t58jcLiAEhyC7lV5hT7mM3MEX9pOyb6+8TVzFliB0x4rzbFw7XTyZPtg2V3W0zxKb5onO+6R/" & \
         "SI1VPaOCnGcQyp7Jb/n92+naxC5hiBR6QLcGttTGfMJVQ7t1BfhQJTrccIPovL/6zMmOQ6TriAruyiQgvo0mjG16ASQ4VTrd" & \
         "UGRCX9yy3xq809dmN7mPRe8mCj1cdLEjiNMj529JP2F6OReE2e2IOn4sdQG1L4Zrydp2zVUF8+yh73Zhe5rl84nnn9LDSuOj" & \
         "91n9PHgfl6vcjBDx8mHv2R7gn7C5Kn1Juqvuh7E7qRjajDOCgsmBQ4JQNRfoOHPBMOoWKjbHpXPVLyRjqVRiEHPj/gTNivNp" & \
         "9eTT7bAyZJMRcm+a4+3zJTa96wemUnLM64C+DPW1aToZs6dzR3MULmyE92v9ILpKXZj89NHj09HJAKbpWtjMgbWK2tjFZN6m" & \
         "nZDhuRbKEIVvCTHI4FBoDSU1RMO5k4+tzoTAQYy5as8nGlSTrj6mhTKoEHAzWOmi6DjhubAjkR21cVu+H8nvw/GNoR+zNJ20" & \
         "9tyBL0Ba7w5jMbyYTja+V7CtixdlHtmethTMm/OeVm6stda9vQH2JcRAYtw1sgLX9blSagDAbCdK90d9JM2NIOzK5eVSE1nS" & \
         "E9G9ndOj4HBjplg3QSDjXKoSlnDULDQLzwycc2qvYuA/W7JFFyUWPCj31Dh0pxN7jnwA2zMmdK/IHgPpLnjB8rL2z84Vj3OF" & \
         "MOW+NUR0o86xraqZoNavhhHSzxKrr/ouES+PdQBaZ05FbEmZ6JBweYA8wJKYRl7hTcBajPcwRQJhEm/ZO35steYSn0ZtAwVf" & \
         "KTryZAg4Jx1SdE9ouf1WA+X7VNG8ZNEvvABedp6UGnDlGBWzYaqOZEnicwtNjPx6RZZiwCrEM3pxLC+EBUCa2yyrEHHnJlvA" & \
         "cDjmCebsVyZ/8A70VjkHommwZTngp1pI5X3uIUO5arsDENQwWVUkp4AKlgZWAnQOI1y0i7ceqkcSWmZ+XEymYTw/aYJtNDNN" & \
         "VF+C/lJ95LhQDPl6CLNKnKAnivuA8pG7VnU3MeogOCaOUhEu2Q9PQsrQhaZ9GR6XY3wRM+LcID+YXrZeZTsJ21ObtIYr7bjB" & \
         "tueU0KCVS7+ETgGhQOUNzvkK7j+Uj0dzHTh0ajSSh+c+uxtFL3xmcBOJHeSSI5H8TNdVT+yjvlfmCqdTK0x9GhpcU/Q4IMRq" & \
         "n5F45WrmCO2E7ugYUF259Redo5j0pGzessslldMNDA+Cqetazi8LmXIYGMfoyDsZN1KTvbed2LlyKqgTNrEuQBzvMyOaLszn" & \
         "cRnMVS1tMK/4g7yPdicOrwOJOi1QkxFeSXZjqezFc2ZbI1N8UFQjqkOrA1CkLrFd4FsFsgi4W3Vd6NTDcrk/vGzcqJ2muDcW" & \
         "H6gPpXsnUQ0DaDb8QkPqeKOaiuHIE+auWGnoJjKsPjgIbTx7anGQuKWwI7Z2lPqn3dx96ezGDZQAueJed27e3keN6FfCMRrQ" & \
         "ZI9ERSD2tUei5SbqcGEeFDVU5bIMZD8YLu7Q7urDmS376VpPx3jEANqNpgwEYW4J56HqlmbCqdkL5ZwD9BfeWmS4BNsWujNq" & \
         "hdVt2/ixqXaSKjtaKFh31NuozkmAV8Hhrfl9IXlCcPZsHMRDVgYqqLxz/SoktmQNoa0QASgpSJ07z+iDlo4isTVMd2zwrF+V" & \
         "8dXHl4gsTVB4F9wwtbu6FqMbL+1PtnLdYYCCUXBGvcC4tTlHGqEYG4ZiWZXHqTIPppJgeom18w8qtBNTg4JTi6PGzxpLSCyr" & \
         "CIB04kgim1NtzZ6uBVJGJZl7k8xQsT7NU67zVhFOhoXuM3afXKx25JTKOyi0OeQLSax9Kt9raq/P9MEJWbmzMrFaYGY/Drdi" & \
         "/LDsRvFQN4sqcSru3m6UO0419aKV5o0xD3mfloMNE4HnPvZyOm5C4ply3w/wNCUb7Asy0C86EP0J3EXcRZ8IhaN0XffWPLeN" & \
         "975QiCfSkXkB/fQdQpQhXlr7jPsgkbE7zWbIyp/RVTTpqhHMbNFdC6mNzq/hsY1Az/B4Lo9UuZail5jGGtZcnGw2U2e7GCnW" & \
         "8UZ6+bA6ccLb7Th8yaEBBh4B6dz52Z1vZjzmfSsa/T980obvroQjYAAAAABJRU5ErkJggg=="
   __Picture "a palette with sRGB", 20, 20, "Pnf2nYNthdgC3Ye6moA/iA==", "8Ib9cfVo4hJqUNrLLeIDeg==", \
         "iVBORw0KGgoAAAANSUhEUgAAABQAAAAUCAMAAAC6V+0/AAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAMAUExURZRV" & \
         "m4lTGRRKX2tINQF0z5Vqlv00RivxWCjN3wQJtOkGw2nBj2i+z1m4tG0nI6yDgLhd3JvVDHmVbnbM4L01+j337y926Sp+YL1i" & \
         "85YBYNalY8vJTpMFAPlWRlEjH2aC/+HWmn3M9tCc95d82sJcRdqtDCNXTfdtPHJ5WQQEQn6SjHJZ+LF0TsuVBV6Paq98WbzW" & \
         "2Ye3vHZJ2xuIhIyNBZvISNYpqaAQvPF+O+6bfO/wCcTw7u4oPuYClh3RBg68/iSYwNt6SiaHFUxkEXMPq+aOnKc00XtPFfas" & \
         "HcA5RWMZuyeWtI1sATTU99pxdwwb4oA1K/IFx5r6Ii8/TI+sFq1JwFd+JTtXRdYVDzBm1CckW1WJICGs0usf+PWtF0dXVKCO" & \
         "FUVQdBbSdyAzwODwQBOyU9t3ocPpTX/hzO0FvoQrAaZVx/gUhJrcJX/U+BfW3fmoGwQz+05MjdEhzpVzuJ1/qfb5Ycec71i7" & \
         "mnsj10yYOYjCx3sZGrLk1Oy4Zv85v9i+QmzNqoUOhTjOhE1tHxFGoKvG81T+9K9smb9yqWL1hY71v7hVV490PtVXB0kQeJGc" & \
         "t+kKoV39rkeIUMqeHq7D+ymbqwlQR5LrQk7Kn0yr5wKGJgRZDmQafOrN4YRg9AZaG0GzNdltkH+krVrS7o6A4LfbL0mPiMJY" & \
         "Kzy7O6e22sN1zdxmqoJTGloCTKoSR0CbBPGslRp6oF2WNnoUDEFvqZgK5isVWPUjaW2Yaokj0I377fnib6e7l2S1vjNt8F+L" & \
         "3Z6jBocjcZr9eczXE1qX9q+7JX0yUGE8daghdHP/vOjkqKeVsG9Uvs7/s7b6Inp40dMp0PwQE99ZhyAz2wbsfzc1ibkozOWg" & \
         "1hd3QCoWdSdAaPqOX03nzMoZU/fK75QQqVG8qjUzr1fd1NYZpzD210MOr9X0BJe455m5xVEg4QzIcYLySnQLnUd7sibwTSaK" & \
         "gpgIvaPUU+TfRkltMLIZk8FMPdpbXbjGRTnT5DTX53VUzEnWOA245yQTwGCcxDcBMpMAAAF0SURBVHicBcFLcpswGABgfvRA" & \
         "EkaAMRjHRNAyk3Yyk1UP0DN00UP0At1k3VP0IO2mh8lMPZOHnWBIBBgL5ftgDWhajWWqw6c1rF7jTVN38OWeKh1oVpOmJtOC" & \
         "Qz468NXEx9KQ0Pq92s/xHKy6GK6v3NbxquRl01hOFJswDeF7i5YEcHWgF8yER1boJIFvNPM6o7p6Fv5Y0Hs/MyX8aJPpExg6" & \
         "LmwQolzY81jC7ZnzSJP8oACGoHxiaLOFn9QqR2/f6p2vRnL5XLTJCLcRllzqi97xZTqnD8IpOviFtxMVDDiKcjl5A6wiF36r" & \
         "h7rn6SOOXFa5Pd90mYY/yV7Mwsstca0fTEu3HDz4Z6FGTYxitEYv1XPabQmBv5//154IXiOzYFQry30s4E5g2WTxfi10hocP" & \
         "eC/iCPpdMMuF5IbPOQTn8txeMtDJ7vqAU1MMEaPymCzZeIJB+umd4m8cEUE9/6PRkILsYjxf0cdKnPQNOaVtNmTv4JWNtorJ" & \
         "38UAAAAASUVORK5CYII="
   __Picture "a palette of 16 with transparent entries", 20, 20, "FeCzT52QCURB4TGyny7Nww==", "2TCQgk9bP87nE8drBHmZTw==", \
         "iVBORw0KGgoAAAANSUhEUgAAABQAAAAUBAMAAAB/pwA+AAAAMFBMVEVkTxPNfQd0nmlVb2SGEo2D4Yr8JS4g+BWUJ4fPYM1/" & \
         "GqQ7k2G0Q2NDadwvcLxDbdSVcVYYAAAABHRSTlMAgP8HX+YVywAAAOdJREFUeJwB3AAj/wI5JZQmDpyVLhfNAoicrIiAPF1v" & \
         "sY0ChiSb1MXoEKtBUALvRvZy/DwTu1BQAklkWUxyHG2kV8IChb2e4AYbfcq7hAKqxUgG50fEHANFArzVAyLv/RAvKMQC7Emo" & \
         "pFfgAkPYDwILWAFXny6KNTDWAmVIRJr5Iu6LQp4C7xb6k16WBBtFOwINzYZljvk2FxPVAv0hkIR+TKTnjv0C0YucR4+x5ivm" & \
         "gwLM/M0aCIKJOYHZAmkJUzQsOXjHb28Cnu7hKR2mDZjQxQIVJsICh3rbc1fpAqAbLzzu5oKDwu8hN1/YnkC0hAAAAABJRU5E" & \
         "rkJggg=="
   __Picture "RGB, 16 bits, with a transparent colour", 20, 20, "iyJIlbJaZ/e5DMgMyrmD0g==", "8Ib9cfVo4hJqUNrLLeIDeg==", \
         "iVBORw0KGgoAAAANSUhEUgAAABQAAAAUEAIAAABSe1YZAAAABnRSTlMAKAAyADyXly4tAAAIQUlEQVR4nA2VCW8c5QGG1zu7" & \
         "O7O7Mzv3Pd8c38x831y7O3vZa+dSaQQV5EBRoY1KC6ilFAiHIDQFCUgTTBMH27ETex07sRMn4CQECBGtWujfqhooset/8OjR" & \
         "o/clyprSd4Kj/cdbz/7q0PGpF5449Nzrr//51bdP/eWtN86+f/KjufOXR5e/3Lrx3cRWa/zw+NMvPv37555/4dDvXnv6xBsn" & \
         "3npv7szp5aunppc+nhs9+Lr3xWQOm51nnzz88nO/PXDs8KtHX3r/Tx9+9N6pMyszZ1bPri4t3tpYtzAc9oe/JHIKmb2AigTR" & \
         "hiwTZ7HrAq6Q1CI1iiQPWHHMrqprYoblDOYemRVKhVLvB1tzEQscR6ATo2La+rno9tq1eQoIDREPohQgqULKfdmNPEt8pKsM" & \
         "9Cc641/PXnDLfEOEZJyRhJ2o2t5EkHMkIAnbkDQyyol0f0zTTU1Jw6Vr9y7RklqGe2HkumI59l0jDtWeGcJUAXJmyAeAQS8s" & \
         "6WrSx9gLQxnThgR5p2XIlb5D+boZRvsL1NXZGf3bfwfdThiSYUXlCXs4PuUnIajlMdcgbMXm1b7gpWY/FcaMwQebS4tUZ003" & \
         "9ghjicbsuLLmxh7f71WZmlZgkM145urCg++yOzw2KrytkCrQLdkmFBBJbVSvxDjORPVcO1rc2LotiB7PK0x7R+UzQp/o4Obj" & \
         "vBswPrffYU0vAmyGakOuSnuzpwczn/Nfq/VBy+qYUS1rgpZq1SoBARp8zga0mjuz3PKl2vm5a14tlgA/gGSa9MK+53APbQNF" & \
         "fkyYWo9Jr25c0R+UFSXFVQHKvi9ViCPaU4OfP8MJDcglWAWYI+125Hc1vdmc1+8uCbBn4lZYpnWpVkEpJE25CSQ/NH2TMRz5" & \
         "entq8uZGTY84385sQpYdQeXEMOjhuFP3KIXbaf9PXk23rm9t6J5rsIWihTTJ4GyByJ947ODBw0mn3PW2XV3+SUwKQGr7fHvt" & \
         "Eq1vsjxTZVmRn2il3qCleN7Q0QhIuqzh4YBDUwvirXM0yKmdCUVrTO7DHRwHUpPixghOdflgIKdoSpy5CNQfm03dA7sGEGuL" & \
         "aaJ3iOTgUwf2HmGIyBG6spu395ualS5/Ss/OshpebAPXylAQqpmFqRTQlmBGkAc11cRnDXX+WvU+eSUPW8E4mzK+aja0VsGR" & \
         "6xQwY72BWrLZ3Jg588Dq11BcN3FKuQlLKon1qEbzxC8OHPrZG8c15GPal4xqGVE9tHV/SWFMpSFP8d3d+O0uYyEoVMRq3XG7" & \
         "Ri5YAIAP3ZvNRbwyaibhD57LtIXUhj7ivMymWn656uBAD+D61sez8U2d2SPVpGKhsM9zxD2eFGm5IxNPHjt4/Ogfcz+GcYGT" & \
         "EONFN+9eXKgnxthuCXoX8TJUedv3mqYrDRtVybVlFTTQAo7n1+laB1nATuwgDlzGebQtwNiwUUWIaC0KjSvq/Fp3iVx3CQOp" & \
         "htBFRWcXU++yqluJiSOPvfLrZ37DAAVrOuhpvZm5+yWT+eqea1sdEjBxok5QbCGW/mNN7NMVBEvlnSmxPfPdHe3LcAJVzCIR" & \
         "YsH06XpY4WTeKRp2OIS2HJGzaDpWvpF7/zAjlxfbwFH9cdm2imNSSyDziHjx3RNv/uFELplKhukzl0Za9tU/q7bqM7oK3W3o" & \
         "1wI6w1xjVzHAEuM1cSu6oH58Uflkk0Nwe5KMU0LZnR4d2algx5mUYKvhhvKStHUGbjXnWVuyaCuzPcGxSmWdL2dD000OECHx" & \
         "5mvPH3v37Z9IX+AhNuaXrivcZyKUiCgOSMGTmeEuXajSWiUDstbL7Mq0Dkbu8lZbR5aXVHsYhlK6Q4NmknYSj5BJU1QtTjrn" & \
         "fZF9dluMklCsehxgq4bhOomiapwX0u3A/i9x5PibF06cDNpjEppb6G6ueMmQ8bCGqEYA3FZH4Do+KbsTIEAFqUFXL9v9m6OR" & \
         "5RZRFIFEChpCtYLUya5WLRQggF63xwTlGbt6CY8266pZo7YnPTmpOUGzS5uxaZkOIydeHcXEJ6+89OHZjwxnIF1bW7iEbc8I" & \
         "6mZOqZTYKAzHaoGEi6gnCfHueeSQaiyu3vj2X9+Ttmo/+ilu6oUANTxXVASrNT7Olsuq56CZCNUzf7UpT1atvqyauwJQZigi" & \
         "tIhMEvlMqGqBQhMvv/vO2ZPvNNPN9dsbqGykfL2YFsXc3iN7uIZSWXcH8KGZqTUZRUx78s6dYJXkJd93A88piC3WcGDIdgWW" & \
         "dhx1MjLWP7kYX79HXcUSGdU8poy0tJc6WktviWEO7FomupDKxQ4mPpg+ffrUaHnl8oVNg3fMQOqGtErYIQhy2nD9MJRk1pji" & \
         "cZMxzvmbP9zRHBfHNE/uJgJRU89oS9YgjbuaqsulknOxtbk8KqdKo9mNPLFbr4olm59IXFHoVCtExFMoc93l0cqPxMn3Rws3" & \
         "atfmUqXYlaBaHbfQUBu3oUwLPiK3x0WznBk/QnpOuL+8fOXvoCroZLGfh5JJkpKejCmZEyixxykcBxPnwcKFOmg3sQEl9VFo" & \
         "AKgPGii3nB2NeegiA4/vS/5mXlkG6vfE9PmdkhXds3xPKWVGaeDKpoy0oC5FJsl1elx3QlKlHNPpZ7cFrVVU9Xajijg9TfN0" & \
         "gCsFOt6uy1ZiQuCnixs3Rp/3BrEXkNAuuLSsxHkWxuLDBt0CltnGhm6urHjffIqQYxF/tWxYZK/HNpySijBwGsru6Y2VQyNI" & \
         "e20by7RRL0bTM5tztx7e4ur9epPfP1RMw5ZYXiAag0kum+hLQGEY6e7i2vWLtRK0NHlvBBwirmhUTOF4V1GvBHqxVwXh9IPz" & \
         "6xvJRokb+z+HRd2v/d/ZygAAAABJRU5ErkJggg=="
   __Picture "grey with alpha", 7, 5, "wFzgRTijXXUYAvs6PrZ+Tw==", "6kQ7XyvVsjtjpgBVuk/TLg==", \
         "iVBORw0KGgoAAAANSUhEUgAAAAcAAAAFCAQAAAAjkz5TAAAAVklEQVR4nAFLALT/BB4gCfn+GR3/CiEHFSgVBPYQCPwSBRMZ" & \
         "AfweAvv6BA3zCxEOGPoTGAv0ChMKBBEVCQ0KFQj6Hh0E6fMfBBEPHAsPAg4h8u4iKQgMCb4TVXfTiqAAAAAASUVORK5CYII="
   __Picture "RGB, 16 bits, Paeth rows", 24, 24, "gttp6GzlZ4E2UATEjcQNbg==", "auoKkzuXsrKlkjbxEY+P6g==", \
         "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYEAIAAAA/hXbsAAAK4klEQVR4nA2Wh3bj2JVFER7SQ3zIOQPMVC6pUrs9bo973KvG" & \
         "//8DdksqUWICCCKZf3DXuSdswBSL+ez7SlCDzHp8evjrb9nnT97U/+4trharp3Tym+EvfymU9YPHxPPw6v779eJHMr+Jn7in" & \
         "4OHTehatuPv7+ef7L8r00U7Wf5fmWe56q+z24fZv99mvcaCUP/zbz7MrQ1vlRbBc+1//eLz79ds95Qd3pvp/j1+9VTEJbqxw" & \
         "Jj1Orv4JSpXwOQ6Kfp6qZ00eqPCNL2ppNDv73Ml2X+sGx1jX80czywSEmz0WNcW+sdqHXXLyBSTpE66PSJ1N9w+C78nflLnk" & \
         "g4mcN9JJuO3FJRg3TJ/S6vqGIGL0aSUSo3WiNrtcoon57QHT/FLar/ilKn2OsAUNYEMfJs70yd3uBDvUZqfRHGRTgiJDoLRq" & \
         "M04kK3b9d2WrDlu4/KvgfsaFw4xLDeqaBxByXUsCahQut/+i2jWxfYsFT/1+pF9nSGQOzniQZstB+fe6VeokQOoRAK/eTrt4" & \
         "aj0yIsUWS2H7itw3ss3DBtDjCPZKwUiDVFcBKhPSShfT2CRwbanYDg7cmTDjytIhZGi18TQ6Dq+5gh79FaSsERxjcVDlyBpR" & \
         "HPrLE8V4BXW3aCXpwIQ6+9Emopx/8yXBCcqokec29N0HQ/ZPhooEpiH0exFh+pGYObHhDYYnq1yur8CCfk329Lu90O6fYcN1" & \
         "fNy2WGEcVaN3XHfbq54jxthm4FWaunJ4rSdHlh3iXrR0W4SBkTn9VIThzalsMEBHA05iGJK0hTERTmlyblzb2nUdYRQLL4t4" & \
         "yhTTGZs1hdeD/j+MKrSsdcQ2nS+JP/vOwMIfAAskVBJLqW4/IsQ1ohBZ95bynvGiLZI+recJTXHW/xgLl7JUC6PaCpIIuAxG" & \
         "KKcBBbhALrXFDNRGb3nVjhdIZUSiznRUnWKDEKCXDOYu4SaaFLOk48ufJJwjAhe/Zvsrj2ZcG5V5XkiTWs6jyH66Bs4QUbsV" & \
         "aSXZffBcyKpySim2n3ahpQUO5aQ+vwyRfJgcQdl9YNeloKfyyf5gpj5t3ps7gVHinILTpRKxR4l59Wm8oKdYJWu86TncFooa" & \
         "L3G+Jh7UhUVczEF05zlz4obnedZqvMNj9tsBHKTmcdZ/n0iyD84ZY3jkMBgKXSsta7zZTA2xRkRsV4kTgwpD/D0WJlsc23go" & \
         "1Ox7FwWaHBovkppsKsKeyo9v9LL9k4pVc/kvz4rNbug0iOuubpiVTSb7kFQH1SBlqV3LmlVHIkJWn+Y/W2WgAq/oVQNl536U" & \
         "rvQPbqGC+GzRDkVb4FgzSeztFto8lMyMDlZFiMizz8j1ZCv3kZgUYzx/fhcbDv9kMcriEBBTPfoypuwK9ZKgySzXQxlHtDBZ" & \
         "UcaE5lsSaiUgXXFl3EaCWR4SJOHN47Hc5zTAwVeO19aCxSPGCLushI4ydwbuDFQBJ94FuWe8bCHIbnx5Amdbx+DUzPIRTcef" & \
         "Q1x7vg9i1fWl84QDVsLjrBN3k0svSOKddt7VvaOY93pMMAorCJFK0qLa8GPkbT0oyfdHmvVNN2UAL36Q0XYh+E35Bdf2iU6d" & \
         "jCvGyMh4Zq1jt5ataPQBjRUTCGSj1NVW26lQdPhenkhuoI5zoRWYCAS8Oq4hzXLvmCYHp++bAyORZyg8GSmia27h0HDbUYP6" & \
         "8QR2SbXV4pVMXaVk8h9oqvDxO6XRETeA7WY6covHk7b7yZLa80Mqc8cHl8dlXkcI41sEQ4FK7AFQHtPki+xUbUP1Q+sriRId" & \
         "/dvvfUsn54Q4TxV2p2nWjvA1xfUxM4JNIhs2JruIvBViKbreW5ldltkl+medZ5cp8yr0ugA+EQWu8P7bnGKK0RN4U7A06qP1" & \
         "iUgp2dFVp+6klHBEKbYcDsmQyoJ+Ri9EDmpSEejuQ2cV2r3GoFhCkU/+BVeRKvFbMf/J85nD+FPVZl2s0F9plwL6kKe6+I+6" & \
         "Bh0N9o6rnNGB52Q3eRBFwXcLpuQdCvn82g4iUSWti7CDyGavl4gT8oOswZmCN50+ntqc1v1blQzfLNgg/A6HOAs0heZ03Iry" & \
         "8tza4mJST/X/f+724Fa8T4PJcaUxdEcUo9ILnFET015ZODCSuYynozlmpK2FH3udl5yCbI5U1G+bNxV2UY0bj/IZmKGIYRaU" & \
         "0UJPMGfkKcWI96GLd9kv4GPkVJ67t35TC8EmqZJtCcmYNGASDkhnibGiRGjcTcUn/u7968gw3C2Azln7wOZhJrUwjBCEqVux" & \
         "hwp9ilj5pPDqi6YZArdgMmknIY0h1t5ZnGPxhlT1cvn5lDo+ZO+5xAm5i9UEI2Zbha0YRTn5XPMn4Jfo/O3rooI1AuxjeKZm" & \
         "lJ/UJhBYiG9TWTEl3zr86lPCeZP/uZxdFVV0lHIL+fuulnscnqpd/gGRv0r/yb2QkQSVu0TyOk7p3Fcf2YCyeeU5jYYV/SOb" & \
         "zlxhYnVqx5B45G6VQQ+0k1qb+GRtcbrgVVM/yeRseeP2C5c2WdrCRtnkcYyMLCAM1HrWSmSwdPmMzA0JFZxG794gq2XunSOD" & \
         "lJnAnK/0lH9nNM8YxPn7XCDNf+ANFQPDQo41x0tOH6884ON6Rxeb9gRjTKYVTwttTKk9gi+chj/5GsfRwM5x1WKNnLNnr5gp" & \
         "DlHkjBYkwohieIU6V4BzZju4ii2vFIy0pnLICKwEr1UGYcefW+SH4JZSDWHNE4Hvp7gww9c6w5ENAzOi5y5LA9VdXKPBpwfB" & \
         "lF5We7qY+moXnfiBCF6gvs2HQqS3KVvYu/vKTjY7HanL//3FEnvNIixA+KeCxYujHtIlMJkU1F7nGKRSuo+W6tk1Bb2j647H" & \
         "LF54brGg+kpg+p5eSm5vaY/2HLcToIiOYRjSpowtUr0yQfjBslyn/iWBir1SJoakJw3wmamqOr2PSOFkc9zLkqBm7ByDZbKT" & \
         "adHKTvLE5mw2M3lb8AyG3gS2RymxCfSu8Pfa3waW55iPTBMiymyNQGL2La7PXyiUYUFqtM6BLkcPbrA1bKqbcxc5ULRIuaKc" & \
         "1jAsfoEHyfNGlLW7p89QGbw2sWHUuLQU01O59DBzMmUsnFeDRmZyL7i7RJl1Scy1EubCo1UVcevs5ficuNYERPaBmMpAYYgw" & \
         "mOFL+pU1tfftk+GaNyrraSSrIahJuT/78tTQespWiinOLaHHoyQlyOkhlNreuyCknunnhV+7I+BlKqfqBiYQXJAQd7TcYLen" & \
         "jomFgVkhm3ekeUkZ2cSdDZAWFeNSasiqPORClvYGAHBHev+QbFr784Mc36a//8qTf2iSqFEKhkfnZRPLuh//PmHwLsScoxQw" & \
         "3vFVJxJPfOjJOw4e0YAIphVl3fG20PN00MGGSeSpLpOqIwfV+/NeFpjk1sd2PbzekVi1eFPxvjoloqvYFdkRlfp8nuy55I+4" & \
         "pK8AIHkVxdaZrYMUiFe4AZ341d3JIxnFc04RXaixvGl0np0fgvOMgWshpJNW/BDHKBoOqznOw9tCVvAvWrpk9pjqqrfXFWDf" & \
         "oEJpzc2Zz1Lf4xMKswUziptV6aNTOUS+obo7DqdD+kGyuMtgW/MD+PleXQQ2xk1B1crNBXkthON9p27Kzt7ETyN7WcrRd4fb" & \
         "XzqEOLuPhOIFCx1W+zGGRj6An4QbEpplwv2NTiabhxZEwnV4Ia7T9KBYWsXsF9xs8X7kFZ0ozsoqsr8CX/QURnS21QWh4916" & \
         "dw4UgvDItkGsBt1gmv0XAP15POPhcV4AAAAASUVORK5CYII="
   __Picture "RGBA with a gamma and chromaticities", 20, 20, "pvTInyUCxFypCZxDGASH0g==", "IDvkEM+GFQ60DLJoO9iJcA==", \
         "iVBORw0KGgoAAAANSUhEUgAAABQAAAAUCAYAAACNiR0NAAAABGdBTUEAALGPC/xhBQAAACBjSFJNAAB6JgAAgIQAAPoAAACA" & \
         "6AAAdTAAAOpgAAA6mAAAF3CculE8AAAFB0lEQVR4nA3RiZabOAJAUUBikUAgQIDEYjB4tytOd+XMJD05p2f+/0O6q5PyUl4w" & \
         "Zpt8wrsPAuH9Ebtfnn8Wi32YJRFYRd6U0E/Zfh+WSxXtxHYvD9J88zVWtjD5D4xKuiwW8Xw156wUaarNFup3EqWT13jp3iuY" & \
         "O8nVY2Y44ttEyYx+Cu2EuKotLKs1dPnfylGFidjWXH9sbWlHE6vXDWG3D6hHFOBRTcY6HitVyChf9DsHtnIuDCcikxAB69bl" & \
         "zHZUy8Q47Y4L0/smST7cUhP1nr7SlYUDdS4T1w+yDc7Ec+CpSsAAXGXpXw27T4kJ6XRgu+lBgHTryAP0wauhzZCb/eT8kNjv" & \
         "nIfFHZHDy91zNYSN5zn4c15GQWB4R1ObbeHcT7G/7Fa5uVejLOAw4z09WVnEaaYFRmhPjqh7t4e3vTL91Jz1tVjznGlzLZCT" & \
         "dV5ztwDP2rJOB3pZs84F60torL86q9YelHpoHx0kx4lezFI8/vzw7WraSUhF8+AF03kfpPmn/vUfVZe/BCZj+CTWneERXHhv" & \
         "eYaWwAQP52Hbk7dv73wnv0qWU2EPIkt8ANQ85kaoNBClYDUR0G7SppmLABtZV/ExM863G+MrciHJGQt7+72O9fAbWEjEFeGQ" & \
         "XbDGX47bCHbwV/K2+135kBDYY7STxra9Pg0tWNSajprpEMiUFGWghFrsTmt5RMN20asG2DU38z3XnX+VklchPMca5Oagw8CB" & \
         "6s3CcT5t+0cq6YFRopl3gzHYFkRyTaDQpmt7xVLlx016jb+OSEZljmkEBU3CLAsNGn+kTPMRZU1WpkEPWwEgJhFCrl2pmErL" & \
         "M57OImfD+hC628Bxca8HcSusaY0P4PNkfgUGvtZVbN1lazwXGGSYiKo0nw/n6Vk2XMllbBZHZ6/lss2JrhbZxE5du3lxRPVh" & \
         "jJK5JFdlItBJf8upvev3Jq8R+jU1McA4HRJZqtUzwr8wLfYwI+hCU3Lv4jrM4L5RTVT7ePsdOVhrUwfNPWRqVjRJoWqQJR2r" & \
         "cy08Ls/IQrZCuktXJHMIFuuNg66pRSPSPuH7zItgqFnUdo6MLaKFZmpe2hCf1m+YiVJLMeFD76b8IKz7J0qcaegZnTOsWXuC" & \
         "l7dN/IK0rvW8C44ETnyI6IeeiUnwmzdJWQOpLBITTdktD3Z79x5lueOAOsxTc0CevnSbiMxP1LcdYCkohdrL3YEU6zQnhXsc" & \
         "MAzhS78LxbMLuoMSnjaRmhDUTRolj1iLf7jXeyQ7E/eCn8POavHJ5uMeFHh4bAKjyvOcepTY/h3GpL48Sr7rLXiOwF/rUv9B" & \
         "dLTFjKxCv0eA5v1bN+MbU+5VqKn+MohK1Zo3bEzr2E6ZIwBAw4+7SvjiTDycyUZobaF/FU9otjF7N0BZTb8EfuP+Y5qrpSoo" & \
         "KwyzG5V04TqicB+a3ZWgEFSFs2WI7BLGDua6Gru6xYMnLxQZgrPBbGsBjaBeVhf+nN3vnpJuSsadvMBP3VXuBWWnj7iPvYrd" & \
         "Wtdc/Z4XRjrohxCg6mqkpsqvVG/JX1bz93/L6g8LYXU8wIQmP4Kw+q1VislmencyF7GbkQ0257rPyNxQiXZTGN6M8Wa4ff5Z" & \
         "XQOz1pk50ZeJn4ehX1dTM4fApk8OlMqBMdN2qfuMNXL5u5eLRUfGvqDCbILgNjJxbWRJHYkhghnW2dzgWn6zF4/Ps5N8mCyl" & \
         "NR08ZMTUxWM7+8Bf2P/+D2GtlnMnQ8NcAAAAAElFTkSuQmCC"
   __Picture "grey with a transparent level", 20, 20, "3UJ3jK7Ov/XApPvXGJ+LYg==", "z1e4uBYWoMt7e43w53qXfA==", \
         "iVBORw0KGgoAAAANSUhEUgAAABQAAAAUCAAAAACo4kLRAAAAAnRSTlMAKEMmZcIAAAGDSURBVHicBcE7b9NAHADw3P3v4ced" & \
         "7Ti+88XO5aVQFcHAgBAwUVViRGXgI8DEDAwIiYoOFRJsqOUx8vUoCU0dx2eb3w/ImNrJ3eX96PDh8t7TO4+Ojk5ewoHes0W7" & \
         "b4QcTOcsXgpJBGT5ZKBSirOQTLm6cgeOUiiu5WzNbForW5UbnbgupXBseWvzLdZVKLwxwcZXCm7vWuO4MzfS9Gpzy6xlA/CA" & \
         "yHYCxEsizJndY47jAB6ntGQmSgowYdkRPcmDCJ6Br5NqPBgmUOs6F8TLzuG49HOR1pQw089QGuzUv0t4EtcRDGWBnaO6OOWy" & \
         "ChE8n5ktI4aEvQ2TD9lF/yUbwFv5R/id9iq7w6ML72bJXAQnHjHDqehWny9/hUTum67QcLYut3mToXc/r3OskkD1IwQvhKXI" & \
         "fnxvA7ZBHVf1NA3gKypP4ze/v3PUhHOcpW7HHbyavSarH39bPvcXfS/Iwh12cFZ++oa3q6hxOYndqLhKe4BzmdXzkZQhDYhL" & \
         "/ADlzv8PVPJzIjKCPT8AAAAASUVORK5CYII="
   set the defaultStack to tWas
   delete stack "PngResultsStack"
end TestPngPicturesDecodeAsTheyDid
